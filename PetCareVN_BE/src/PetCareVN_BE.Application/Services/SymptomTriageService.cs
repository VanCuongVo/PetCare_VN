using System.Globalization;
using System.Text;
using System.Text.Json;
using PetCareVN_BE.Application.Common.Helpers;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.SymptomTriage;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class SymptomTriageService : ISymptomTriageService
{
    private const string FeatureCode = "SYMPTOM_TRIAGE";
    private const string TriageFolder = "triage";

    private static readonly string[] EmergencyKeywords =
    [
        "co giat", "co giật", "bat tinh", "bất tỉnh", "hon me", "hôn mê",
        "khó thở", "kho tho", "tím tái", "tim tai", "chảy máu không cầm",
        "nôn ra máu", "non ra mau", "đi ngoài ra máu", "di ngoai ra mau",
        "thuốc chuột", "thuoc chuot", "ngộ độc", "ngo doc", "hoa ly", "socola", "xylitol"
    ];

    private readonly IUnitOfWork _unitOfWork;
    private readonly ISymptomTriageAiService _aiService;
    private readonly IFileStorageService _fileStorageService;

    public SymptomTriageService(
        IUnitOfWork unitOfWork,
        ISymptomTriageAiService aiService,
        IFileStorageService fileStorageService)
    {
        _unitOfWork = unitOfWork;
        _aiService = aiService;
        _fileStorageService = fileStorageService;
    }

    public async Task<ApiResponse<SymptomTriageQuotaResponse>> GetQuotaAsync(Guid userId, CancellationToken ct = default)
    {
        var summary = await BuildQuotaSummaryAsync(userId, ct);
        return ApiResponse<SymptomTriageQuotaResponse>.Ok(summary, "Lấy thông tin lượt sàng lọc thành công.");
    }

    public async Task<ApiResponse<SymptomTriageResponse>> AnalyzePetSymptomsAsync(
        Guid userId,
        Guid petId,
        string symptomsText,
        Stream? imageStream,
        string? imageFileName,
        string? imageContentType,
        CancellationToken ct = default)
    {
        var trimmedSymptoms = (symptomsText ?? string.Empty).Trim();
        if (trimmedSymptoms.Length < 10 || trimmedSymptoms.Length > 1000)
        {
            return ApiResponse<SymptomTriageResponse>.Fail(
                "Vui lòng mô tả triệu chứng hoặc câu hỏi tối thiểu 10 ký tự và tối đa 1000 ký tự.",
                400,
                ApiErrorCodeHelper.SymptomTextTooShort);
        }

        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<SymptomTriageResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var config = await GetActiveConfigAsync(ct);
        var limit = config?.MonthlyFreeQuota > 0 ? config.MonthlyFreeQuota : 5;
        var maxImageMb = config?.MaxImageSizeMb > 0 ? config.MaxImageSizeMb : 5;
        var (periodKey, resetDate) = GetCurrentVietnamPeriod();
        var now = DateTime.UtcNow;

        var activeSub = await _unitOfWork.UserAiSubscriptions.FirstOrDefaultAsync(
            x => x.UserId == userId && x.Status == "ACTIVE" && x.EndAt > now, ct);
        var subHasQuota = activeSub is not null && (activeSub.IsUnlimited || activeSub.UsedInPeriod < activeSub.MonthlyLimit);

        var usage = await _unitOfWork.AiFeatureUsages.FirstOrDefaultAsync(
            x => x.UserId == userId && x.FeatureCode == FeatureCode && x.PeriodKey == periodKey, ct);
        var freeRemaining = Math.Max(0, limit - (usage?.UsedCount ?? 0));

        var wallet = await _unitOfWork.UserAiWallets.FirstOrDefaultAsync(x => x.UserId == userId, ct);
        var bonusCredits = wallet?.BonusCredits ?? 0;

        string? quotaSource = subHasQuota
            ? "SUBSCRIPTION"
            : (freeRemaining > 0 ? "FREE_MONTHLY" : (bonusCredits > 0 ? "BONUS_CREDIT" : null));

        if (quotaSource is null)
        {
            return ApiResponse<SymptomTriageResponse>.Fail(
                $"Bạn đã hết toàn bộ lượt miễn phí tháng này ({limit}/{limit}) và lượt mua lẻ. Vui lòng mua thêm gói để tiếp tục sử dụng AI.",
                429,
                ApiErrorCodeHelper.TriageQuotaExceeded);
        }

        byte[]? imageBytes = null;
        string? detectedMime = null;
        if (imageStream is not null)
        {
            var (bytes, _, mime) = await ImageValidationHelper.ReadAndValidateImageAsync(
                imageStream, maxImageMb * 1024L * 1024L, ct);
            imageBytes = bytes;
            detectedMime = mime;
        }

        // Lightweight RAG: match active ToxicityItems against user prompt
        var isCat = pet.Breed.Species.Code.Contains("CAT", StringComparison.OrdinalIgnoreCase)
            || pet.Breed.Species.Name.Contains("mèo", StringComparison.OrdinalIgnoreCase);
        var matchedToxicity = await MatchToxicityKnowledgeAsync(trimmedSymptoms, isCat, ct);
        var knowledgeBlock = BuildKnowledgeBlock(matchedToxicity, isCat);

        var recentRecords = await _unitOfWork.MedicalRecords.FindAsync(r => r.PetId == petId, ct);
        var recentSummary = string.Join("; ", recentRecords
            .OrderByDescending(r => r.EventDate)
            .Take(3)
            .Select(r => $"{r.Title} ({r.EventDate:dd/MM/yyyy})"));

        var ageSummary = pet.DateOfBirth.HasValue
            ? (pet.IsBirthDateEstimated ? $"Ước tính sinh {pet.DateOfBirth.Value:dd/MM/yyyy}" : $"Sinh {pet.DateOfBirth.Value:dd/MM/yyyy}")
            : "Chưa rõ";

        var petContext = new SymptomTriagePetContext(
            pet.Breed.Species.Name,
            pet.CustomBreedName ?? pet.Breed.Name,
            pet.Gender.ToString(),
            ageSummary,
            pet.WeightKg.HasValue ? (double)pet.WeightKg.Value : null,
            pet.IsNeutered,
            pet.Allergies,
            pet.MedicalConditions,
            string.IsNullOrWhiteSpace(recentSummary) ? null : recentSummary,
            knowledgeBlock);

        // Call AI FIRST — never deduct quota on AI failure or irrelevant image!
        var aiResult = await _aiService.AnalyzeAsync(
            petContext,
            trimmedSymptoms,
            imageBytes,
            detectedMime,
            config?.Model ?? "gemini-3.5-flash-lite",
            config?.ApiKey,
            config?.Temperature ?? 0.2,
            config?.TimeoutSeconds ?? 60,
            config?.CustomPromptNotes,
            ct);

        if (!aiResult.IsRelevantImage)
        {
            return ApiResponse<SymptomTriageResponse>.Fail(
                string.IsNullOrWhiteSpace(aiResult.RejectReason)
                    ? "Ảnh đính kèm không liên quan đến thú cưng hoặc triệu chứng cần kiểm tra. Lượt của bạn không bị trừ."
                    : aiResult.RejectReason,
                400,
                ApiErrorCodeHelper.TriageIrrelevantImage);
        }

        // Safety guardrail: emergency keywords OR matched TOXIC item for pet's species forces RED
        var lowerSymptoms = NormalizeText(trimmedSymptoms);
        var hasEmergencyKeyword = EmergencyKeywords.Any(k => lowerSymptoms.Contains(NormalizeText(k), StringComparison.Ordinal));
        var hasToxicMatch = matchedToxicity.Any(m => m.RiskLevelForPet == "TOXIC");
        var riskLevel = (hasEmergencyKeyword || hasToxicMatch) ? "RED" : aiResult.RiskLevel;

        string? attachmentUrl = null;
        if (imageBytes is not null)
        {
            using var ms = new MemoryStream(imageBytes);
            attachmentUrl = await _fileStorageService.UploadImageAsync(
                ms, imageFileName ?? "symptom.jpg", detectedMime ?? "image/jpeg", TriageFolder, ct);
        }

        // Deduct quota according to priority order ONLY after success
        if (quotaSource == "SUBSCRIPTION" && activeSub is not null && !activeSub.IsUnlimited)
        {
            activeSub.UsedInPeriod += 1;
            activeSub.UpdatedAt = now;
            _unitOfWork.UserAiSubscriptions.Update(activeSub);
        }
        else if (quotaSource == "FREE_MONTHLY")
        {
            if (usage is null)
            {
                usage = new AiFeatureUsage
                {
                    UserId = userId,
                    FeatureCode = FeatureCode,
                    PeriodKey = periodKey,
                    UsedCount = 1,
                    QuotaLimitSnapshot = limit,
                    CreatedAt = now
                };
                await _unitOfWork.AiFeatureUsages.AddAsync(usage, ct);
            }
            else
            {
                usage.UsedCount += 1;
                usage.QuotaLimitSnapshot = limit;
                usage.UpdatedAt = now;
                _unitOfWork.AiFeatureUsages.Update(usage);
            }
            freeRemaining = Math.Max(0, limit - usage.UsedCount);
        }
        else if (quotaSource == "BONUS_CREDIT" && wallet is not null)
        {
            wallet.BonusCredits = Math.Max(0, wallet.BonusCredits - 1);
            wallet.UpdatedAt = now;
            _unitOfWork.UserAiWallets.Update(wallet);
            bonusCredits = wallet.BonusCredits;
        }

        var entity = new SymptomTriageRecord
        {
            UserId = userId,
            PetId = petId,
            SymptomsText = trimmedSymptoms,
            AttachmentUrl = attachmentUrl,
            RiskLevel = riskLevel,
            Summary = aiResult.Summary.Length > 600 ? aiResult.Summary[..600] : aiResult.Summary,
            PossibleCausesJson = JsonSerializer.Serialize(aiResult.PossibleCauses),
            HomeCareTipsJson = JsonSerializer.Serialize(aiResult.HomeCareTips),
            RedFlagsJson = JsonSerializer.Serialize(aiResult.RedFlags),
            MatchedToxicityCodesJson = JsonSerializer.Serialize(matchedToxicity.Select(x => x.Code).ToList()),
            QuotaSource = quotaSource,
            ModelUsed = aiResult.ModelUsed,
            Confidence = aiResult.Confidence,
            LatencyMs = aiResult.LatencyMs,
            CreatedAt = now
        };

        await _unitOfWork.SymptomTriageRecords.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        var isUnlimited = activeSub?.IsUnlimited == true;
        var subRemaining = activeSub is null ? 0 : (activeSub.IsUnlimited ? 9999 : Math.Max(0, activeSub.MonthlyLimit - activeSub.UsedInPeriod));
        var totalAvail = isUnlimited ? 9999 : freeRemaining + bonusCredits + subRemaining;

        return ApiResponse<SymptomTriageResponse>.Ok(
            MapRecord(entity, matchedToxicity, freeRemaining, limit, bonusCredits, totalAvail, isUnlimited, resetDate),
            "Đã hoàn tất đánh giá triệu chứng sơ bộ.");
    }

    public async Task<ApiResponse<List<SymptomTriageResponse>>> GetHistoryAsync(Guid userId, Guid petId, CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
            return ApiResponse<List<SymptomTriageResponse>>.Fail(ApiMessageHelper.Pet.NotFound, 404, ApiErrorCodeHelper.PetNotFound);

        var quota = await BuildQuotaSummaryAsync(userId, ct);
        var allTox = (await _unitOfWork.ToxicityItems.FindAsync(x => x.IsActive, ct)).ToDictionary(x => x.Code, StringComparer.OrdinalIgnoreCase);
        var isCat = pet.Breed.Species.Code.Contains("CAT", StringComparison.OrdinalIgnoreCase)
            || pet.Breed.Species.Name.Contains("mèo", StringComparison.OrdinalIgnoreCase);

        var items = await _unitOfWork.SymptomTriageRecords.FindAsync(x => x.UserId == userId && x.PetId == petId, ct);
        var result = items
            .OrderByDescending(x => x.CreatedAt)
            .Take(20)
            .Select(x =>
            {
                var codes = DeserializeList(x.MatchedToxicityCodesJson);
                var matched = codes
                    .Where(allTox.ContainsKey)
                    .Select(c => ToMatchedDto(allTox[c], isCat))
                    .ToList();
                return MapRecord(x, matched, quota.FreeRemaining, quota.MonthlyQuotaLimit, quota.BonusCredits, quota.TotalAvailableCredits, quota.IsUnlimited, quota.ResetDate);
            })
            .ToList();

        return ApiResponse<List<SymptomTriageResponse>>.Ok(result, "Lấy lịch sử sàng lọc thành công.");
    }

    public async Task<ApiResponse<List<SymptomTriageConfigResponse>>> AdminGetConfigsAsync(CancellationToken ct = default)
    {
        var configs = await _unitOfWork.SymptomTriageConfigs.GetAllAsync(ct);
        return ApiResponse<List<SymptomTriageConfigResponse>>.Ok(
            configs.OrderByDescending(x => x.IsActive).ThenBy(x => x.Name).Select(MapConfig).ToList(),
            "Lấy cấu hình AI sàng lọc thành công.");
    }

    public async Task<ApiResponse<SymptomTriageConfigResponse>> AdminUpdateConfigAsync(
        Guid id,
        UpdateSymptomTriageConfigRequest request,
        CancellationToken ct = default)
    {
        var config = await _unitOfWork.SymptomTriageConfigs.GetByIdAsync(id, ct);
        if (config is null)
            return ApiResponse<SymptomTriageConfigResponse>.Fail("Không tìm thấy cấu hình AI sàng lọc.", 404, ApiErrorCodeHelper.NotFound);
        if (request.MonthlyFreeQuota is < 1 or > 100)
            return ApiResponse<SymptomTriageConfigResponse>.Fail("Số lượt miễn phí mỗi tháng phải từ 1 đến 100.", 400, ApiErrorCodeHelper.ValidationError);

        config.Name = string.IsNullOrWhiteSpace(request.Name) ? config.Name : request.Name.Trim();
        config.Model = string.IsNullOrWhiteSpace(request.Model) ? config.Model : request.Model.Trim();
        if (request.ClearApiKey) config.ApiKey = null;
        else if (!string.IsNullOrWhiteSpace(request.ApiKey)) config.ApiKey = request.ApiKey.Trim();
        config.MonthlyFreeQuota = request.MonthlyFreeQuota;
        config.MaxImageSizeMb = Math.Clamp(request.MaxImageSizeMb, 1, 20);
        config.TimeoutSeconds = Math.Clamp(request.TimeoutSeconds, 10, 120);
        config.Temperature = Math.Clamp(request.Temperature, 0.0, 1.0);
        config.CustomPromptNotes = StringHelper.NormalizeNullable(request.CustomPromptNotes);
        config.IsActive = request.IsActive;
        config.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.SymptomTriageConfigs.Update(config);
        await _unitOfWork.SaveChangesAsync(ct);
        return ApiResponse<SymptomTriageConfigResponse>.Ok(MapConfig(config), "Đã cập nhật cấu hình AI sàng lọc.");
    }

    private async Task<SymptomTriageQuotaResponse> BuildQuotaSummaryAsync(Guid userId, CancellationToken ct)
    {
        var config = await GetActiveConfigAsync(ct);
        var limit = config?.MonthlyFreeQuota > 0 ? config.MonthlyFreeQuota : 5;
        var (periodKey, resetDate) = GetCurrentVietnamPeriod();
        var usage = await _unitOfWork.AiFeatureUsages.FirstOrDefaultAsync(
            x => x.UserId == userId && x.FeatureCode == FeatureCode && x.PeriodKey == periodKey, ct);
        var used = usage?.UsedCount ?? 0;
        var freeRemaining = Math.Max(0, limit - used);

        var wallet = await _unitOfWork.UserAiWallets.FirstOrDefaultAsync(x => x.UserId == userId, ct);
        var bonusCredits = wallet?.BonusCredits ?? 0;

        var now = DateTime.UtcNow;
        var activeSub = await _unitOfWork.UserAiSubscriptions.FirstOrDefaultAsync(
            x => x.UserId == userId && x.Status == "ACTIVE" && x.EndAt > now, ct);

        ActiveSubscriptionDto? subDto = null;
        var subRemaining = 0;
        var isUnlimited = false;
        if (activeSub is not null)
        {
            var pkg = await _unitOfWork.AiPackages.GetByIdAsync(activeSub.PackageId, ct);
            isUnlimited = activeSub.IsUnlimited;
            subRemaining = isUnlimited ? 9999 : Math.Max(0, activeSub.MonthlyLimit - activeSub.UsedInPeriod);
            subDto = new ActiveSubscriptionDto
            {
                PackageName = pkg?.Name ?? "PetCare Plus",
                MonthlyLimit = activeSub.MonthlyLimit,
                UsedInPeriod = activeSub.UsedInPeriod,
                IsUnlimited = activeSub.IsUnlimited,
                EndAt = activeSub.EndAt
            };
        }

        var totalAvail = isUnlimited ? 9999 : freeRemaining + bonusCredits + subRemaining;
        return new SymptomTriageQuotaResponse
        {
            FeatureCode = FeatureCode,
            PeriodKey = periodKey,
            UsedCount = used,
            MonthlyQuotaLimit = limit,
            RemainingQuota = freeRemaining,
            FreeRemaining = freeRemaining,
            BonusCredits = bonusCredits,
            TotalAvailableCredits = totalAvail,
            IsUnlimited = isUnlimited,
            ActiveSubscription = subDto,
            ResetDate = resetDate
        };
    }

    private async Task<List<MatchedToxicityItemDto>> MatchToxicityKnowledgeAsync(string text, bool isCat, CancellationToken ct)
    {
        var normalized = NormalizeText(text);
        var all = await _unitOfWork.ToxicityItems.FindAsync(x => x.IsActive, ct);
        var matched = new List<MatchedToxicityItemDto>();

        foreach (var item in all)
        {
            var candidates = new List<string> { item.NameVi, item.NameEn };
            if (!string.IsNullOrWhiteSpace(item.Aliases))
                candidates.AddRange(item.Aliases.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));

            var isMatch = candidates.Any(c =>
            {
                var token = NormalizeText(c);
                return token.Length >= 2 && normalized.Contains(token, StringComparison.Ordinal);
            });

            if (isMatch)
                matched.Add(ToMatchedDto(item, isCat));

            if (matched.Count >= 5) break;
        }
        return matched;
    }

    private static string? BuildKnowledgeBlock(List<MatchedToxicityItemDto> matched, bool isCat)
    {
        if (matched.Count == 0) return null;
        var speciesLabel = isCat ? "Mèo" : "Chó";
        return string.Join("\n\n", matched.Select(m =>
            $"- [{m.Code}] {m.NameVi} | Mức rủi ro với {speciesLabel}: {m.RiskLevelForPet}\n" +
            $"  Tóm tắt: {m.Summary}\n" +
            $"  Xử trí ban đầu: {m.FirstAidSteps ?? "Liên hệ bác sĩ thú y để được hướng dẫn."}"));
    }

    private static MatchedToxicityItemDto ToMatchedDto(ToxicityItem item, bool isCat) => new()
    {
        Code = item.Code,
        NameVi = item.NameVi,
        RiskLevelForPet = isCat ? item.CatRiskLevel : item.DogRiskLevel,
        Summary = item.Summary,
        FirstAidSteps = item.FirstAidSteps
    };

    private async Task<SymptomTriageConfig?> GetActiveConfigAsync(CancellationToken ct)
        => await _unitOfWork.SymptomTriageConfigs.FirstOrDefaultAsync(x => x.IsActive, ct);

    private static (string PeriodKey, string ResetDate) GetCurrentVietnamPeriod()
    {
        var vnNow = DateTime.UtcNow.AddHours(7);
        var periodKey = $"{vnNow.Year:D4}-{vnNow.Month:D2}";
        var nextMonth = new DateTime(vnNow.Year, vnNow.Month, 1).AddMonths(1);
        return (periodKey, nextMonth.ToString("yyyy-MM-dd"));
    }

    private static string NormalizeText(string input)
    {
        var lower = input.Trim().ToLowerInvariant().Replace('đ', 'd');
        var decomposed = lower.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(decomposed.Length);
        foreach (var ch in decomposed)
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark) sb.Append(ch);
        return sb.ToString().Normalize(NormalizationForm.FormC);
    }

    private static List<string> DeserializeList(string json)
    {
        try { return JsonSerializer.Deserialize<List<string>>(json) ?? new List<string>(); }
        catch { return new List<string>(); }
    }

    private static string ResolveRiskLabel(string riskLevel) => riskLevel switch
    {
        "GREEN" => "Theo dõi tại nhà",
        "RED" => "Cần đi cấp cứu ngay",
        _ => "Nên đi khám trong 24 giờ"
    };

    private static SymptomTriageResponse MapRecord(
        SymptomTriageRecord x,
        List<MatchedToxicityItemDto> matched,
        int freeRemaining,
        int limit,
        int bonusCredits,
        int totalAvailable,
        bool isUnlimited,
        string resetDate) => new()
    {
        Id = x.Id,
        PetId = x.PetId,
        SymptomsText = x.SymptomsText,
        RiskLevel = x.RiskLevel,
        RiskLabel = ResolveRiskLabel(x.RiskLevel),
        Summary = x.Summary,
        PossibleCauses = DeserializeList(x.PossibleCausesJson),
        HomeCareTips = DeserializeList(x.HomeCareTipsJson),
        RedFlags = DeserializeList(x.RedFlagsJson),
        MatchedToxicityItems = matched,
        QuotaSource = x.QuotaSource,
        Disclaimer = SymptomTriageResponse.DefaultDisclaimer,
        AttachmentUrl = x.AttachmentUrl,
        Confidence = x.Confidence,
        RemainingQuota = freeRemaining,
        MonthlyQuotaLimit = limit,
        BonusCredits = bonusCredits,
        TotalAvailableCredits = totalAvailable,
        IsUnlimited = isUnlimited,
        ResetDate = resetDate,
        CreatedAt = x.CreatedAt
    };

    private static SymptomTriageConfigResponse MapConfig(SymptomTriageConfig x) => new()
    {
        Id = x.Id,
        Name = x.Name,
        Model = x.Model,
        HasCustomApiKey = !string.IsNullOrWhiteSpace(x.ApiKey),
        MonthlyFreeQuota = x.MonthlyFreeQuota,
        MaxImageSizeMb = x.MaxImageSizeMb,
        TimeoutSeconds = x.TimeoutSeconds,
        Temperature = x.Temperature,
        CustomPromptNotes = x.CustomPromptNotes,
        IsActive = x.IsActive,
        UpdatedAt = x.UpdatedAt
    };
}
