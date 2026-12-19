using PetCareVN_BE.Application.Common.Helpers;
using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class MedicalRecordService : IMedicalRecordService
{
    private const string AttachmentFolder = "pets/medical-records";
    private const int MaxBatchSize = 20;
    private const int OcrMaxPerHour = 10;
    private const int OcrMaxPerDay = 30;

    private readonly IUnitOfWork _unitOfWork;
    private readonly IFileStorageService _fileStorageService;
    private readonly IMedicalOcrService _medicalOcrService;
    private readonly IRateLimitService _rateLimitService;
    private readonly IPetShareService _petShareService;

    public MedicalRecordService(
        IUnitOfWork unitOfWork,
        IFileStorageService fileStorageService,
        IMedicalOcrService medicalOcrService,
        IRateLimitService rateLimitService,
        IPetShareService petShareService)
    {
        _unitOfWork = unitOfWork;
        _fileStorageService = fileStorageService;
        _medicalOcrService = medicalOcrService;
        _rateLimitService = rateLimitService;
        _petShareService = petShareService;
    }

    public async Task<ApiResponse<PagedResponse<MedicalRecordResponse>>> GetTimelineAsync(
        Guid userId,
        Guid petId,
        MedicalRecordQueryRequest query,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PagedResponse<MedicalRecordResponse>>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var page = Math.Max(query.Page, 1);
        var pageSize = Math.Clamp(query.PageSize, 1, 50);

        var (items, totalCount) = await _unitOfWork.MedicalRecords.GetTimelinePagedAsync(
            petId,
            query.RecordTypeId,
            query.FromDate,
            query.ToDate,
            StringHelper.NormalizeNullable(query.Keyword),
            page,
            pageSize,
            ct);

        var paged = new PagedResponse<MedicalRecordResponse>
        {
            Items = items.Select(r => r.ToResponse()).ToList(),
            Page = page,
            PageSize = pageSize,
            TotalCount = totalCount
        };

        return ApiResponse<PagedResponse<MedicalRecordResponse>>.Ok(
            paged,
            ApiMessageHelper.MedicalRecord.GetTimelineSuccess);
    }

    public async Task<ApiResponse<MedicalRecordResponse>> GetByIdAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var record = await _unitOfWork.MedicalRecords.GetByIdWithTypeAsync(recordId, petId, ct);
        if (record is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.MedicalRecord.NotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordNotFound);
        }

        return ApiResponse<MedicalRecordResponse>.Ok(
            record.ToResponse(),
            ApiMessageHelper.MedicalRecord.GetDetailSuccess);
    }

    public async Task<ApiResponse<MedicalRecordResponse>> CreateAsync(
        Guid userId,
        Guid petId,
        CreateMedicalRecordRequest request,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        if (request.NextDueDate.HasValue && request.NextDueDate.Value < request.EventDate)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Validation.NextDueDateBeforeEventDate,
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var recordType = await _unitOfWork.MedicalRecordTypes.FirstOrDefaultAsync(
            t => t.Id == request.RecordTypeId && t.Status == CatalogStatus.Active,
            ct);

        if (recordType is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        var record = new MedicalRecord
        {
            PetId = petId,
            RecordTypeId = recordType.Id,
            Title = request.Title.Trim(),
            EventDate = request.EventDate,
            NextDueDate = request.NextDueDate,
            ClinicName = StringHelper.NormalizeNullable(request.ClinicName),
            VeterinarianName = StringHelper.NormalizeNullable(request.VeterinarianName),
            Notes = StringHelper.NormalizeNullable(request.Notes),
            Status = RecordStatus.Active,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.MedicalRecords.AddAsync(record, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse<MedicalRecordResponse>.Created(
            record.ToResponse(recordType),
            ApiMessageHelper.MedicalRecord.CreateSuccess);
    }

    public async Task<ApiResponse<OcrExtractResponse>> ScanOcrAsync(
        Guid userId,
        Guid petId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<OcrExtractResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var hourAllowed = await _rateLimitService.IsAllowedAsync(
            $"ratelimit:ocr:{userId}:hour",
            OcrMaxPerHour,
            TimeSpan.FromHours(1),
            ct);

        var dayAllowed = hourAllowed && await _rateLimitService.IsAllowedAsync(
            $"ratelimit:ocr:{userId}:day",
            OcrMaxPerDay,
            TimeSpan.FromHours(24),
            ct);

        if (!dayAllowed)
        {
            return ApiResponse<OcrExtractResponse>.Fail(
                ApiMessageHelper.Ocr.RateLimitExceeded,
                429,
                ApiErrorCodeHelper.RateLimitExceeded);
        }

        // Check shared AI quota pool (Subscription -> Monthly Free -> Bonus Credits)
        const string sharedFeatureCode = "SYMPTOM_TRIAGE";
        var vnNow = DateTime.UtcNow.AddHours(7);
        var periodKey = $"{vnNow.Year:D4}-{vnNow.Month:D2}";
        var nowUtc = DateTime.UtcNow;

        var triageConfig = await _unitOfWork.SymptomTriageConfigs.FirstOrDefaultAsync(x => x.IsActive, ct);
        var freeLimit = triageConfig?.MonthlyFreeQuota > 0 ? triageConfig.MonthlyFreeQuota : 5;

        var activeSub = await _unitOfWork.UserAiSubscriptions.FirstOrDefaultAsync(
            x => x.UserId == userId && x.Status == "ACTIVE" && x.EndAt > nowUtc, ct);
        var subHasQuota = activeSub is not null && (activeSub.IsUnlimited || activeSub.UsedInPeriod < activeSub.MonthlyLimit);

        var usage = await _unitOfWork.AiFeatureUsages.FirstOrDefaultAsync(
            x => x.UserId == userId && x.FeatureCode == sharedFeatureCode && x.PeriodKey == periodKey, ct);
        var freeRemaining = Math.Max(0, freeLimit - (usage?.UsedCount ?? 0));

        var wallet = await _unitOfWork.UserAiWallets.FirstOrDefaultAsync(x => x.UserId == userId, ct);
        var bonusCredits = wallet?.BonusCredits ?? 0;

        string? quotaSource = subHasQuota
            ? "SUBSCRIPTION"
            : (freeRemaining > 0 ? "FREE_MONTHLY" : (bonusCredits > 0 ? "BONUS_CREDIT" : null));

        if (quotaSource is null)
        {
            return ApiResponse<OcrExtractResponse>.Fail(
                $"Bạn đã hết lượt sử dụng AI miễn phí tháng này ({freeLimit}/{freeLimit}, dùng chung cho Quét OCR & AI Sàng lọc) và lượt mua lẻ. Vui lòng mua thêm gói để tiếp tục.",
                429,
                ApiErrorCodeHelper.TriageQuotaExceeded);
        }

        var (imageBytes, _, detectedMimeType) = await ImageValidationHelper.ReadAndValidateImageAsync(fileStream, ct: ct);

        var activeTypes = await _unitOfWork.MedicalRecordTypes.FindAsync(
            t => t.Status == CatalogStatus.Active,
            ct);

        var orderedTypes = activeTypes
            .OrderBy(t => t.DisplayOrder)
            .ThenBy(t => t.Name)
            .ToList();

        if (orderedTypes.Count == 0)
        {
            return ApiResponse<OcrExtractResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        var typeContexts = orderedTypes
            .Select(t => new OcrRecordTypeContext(t.Id, t.Code, t.Name))
            .ToList();

        var rawResult = await _medicalOcrService.ExtractMedicalRecordsAsync(
            imageBytes,
            detectedMimeType,
            pet.Breed.Species.Name,
            typeContexts,
            ct);

        if (!rawResult.IsAllowedDocument)
        {
            var reason = !string.IsNullOrWhiteSpace(rawResult.RejectReason)
                ? rawResult.RejectReason
                : "Ảnh không thuộc loại hồ sơ y tế thú cưng được phép quét OCR.";

            return ApiResponse<OcrExtractResponse>.Fail(
                reason,
                400,
                ApiErrorCodeHelper.OcrInvalidDocumentType);
        }

        if (rawResult.Items.Count == 0)
        {
            var message = rawResult.Warnings.Count > 0
                ? rawResult.Warnings[0]
                : ApiMessageHelper.Ocr.NoDataDetected;

            return ApiResponse<OcrExtractResponse>.Fail(
                message,
                400,
                ApiErrorCodeHelper.OcrNoDataDetected);
        }

        var typeByCode = orderedTypes.ToDictionary(t => t.Code, StringComparer.OrdinalIgnoreCase);
        var fallbackType = typeByCode.GetValueOrDefault("OTHER") ?? orderedTypes[0];

        var mappedItems = rawResult.Items
            .Where(item => !string.IsNullOrWhiteSpace(item.Title))
            .Select(item =>
            {
                var resolvedType = !string.IsNullOrWhiteSpace(item.RecordTypeCode)
                                   && typeByCode.TryGetValue(item.RecordTypeCode.Trim(), out var matched)
                    ? matched
                    : fallbackType;

                return new OcrExtractedItemResponse
                {
                    RecordTypeId = resolvedType.Id,
                    RecordTypeCode = resolvedType.Code,
                    RecordTypeName = resolvedType.Name,
                    Title = item.Title.Trim(),
                    EventDate = item.EventDate,
                    NextDueDate = item.NextDueDate,
                    ClinicName = StringHelper.NormalizeNullable(item.ClinicName),
                    VeterinarianName = StringHelper.NormalizeNullable(item.VeterinarianName),
                    Notes = StringHelper.NormalizeNullable(item.Notes),
                    Confidence = Math.Clamp(item.Confidence, 0.0, 1.0),
                    LowConfidenceFields = item.LowConfidenceFields ?? new List<string>()
                };
            })
            .ToList();

        if (mappedItems.Count == 0)
        {
            return ApiResponse<OcrExtractResponse>.Fail(
                ApiMessageHelper.Ocr.NoDataDetected,
                400,
                ApiErrorCodeHelper.OcrNoDataDetected);
        }

        // Deduct 1 shared AI credit ONLY after OCR succeeded and extracted valid items
        if (quotaSource == "SUBSCRIPTION" && activeSub is not null && !activeSub.IsUnlimited)
        {
            activeSub.UsedInPeriod += 1;
            activeSub.UpdatedAt = nowUtc;
            _unitOfWork.UserAiSubscriptions.Update(activeSub);
            await _unitOfWork.SaveChangesAsync(ct);
        }
        else if (quotaSource == "FREE_MONTHLY")
        {
            if (usage is null)
            {
                await _unitOfWork.AiFeatureUsages.AddAsync(new AiFeatureUsage
                {
                    UserId = userId,
                    FeatureCode = sharedFeatureCode,
                    PeriodKey = periodKey,
                    UsedCount = 1,
                    QuotaLimitSnapshot = freeLimit,
                    CreatedAt = nowUtc
                }, ct);
            }
            else
            {
                usage.UsedCount += 1;
                usage.QuotaLimitSnapshot = freeLimit;
                usage.UpdatedAt = nowUtc;
                _unitOfWork.AiFeatureUsages.Update(usage);
            }
            await _unitOfWork.SaveChangesAsync(ct);
        }
        else if (quotaSource == "BONUS_CREDIT" && wallet is not null)
        {
            wallet.BonusCredits = Math.Max(0, wallet.BonusCredits - 1);
            wallet.UpdatedAt = nowUtc;
            _unitOfWork.UserAiWallets.Update(wallet);
            await _unitOfWork.SaveChangesAsync(ct);
        }

        var response = new OcrExtractResponse
        {
            DocumentCategoryCode = rawResult.DocumentCategoryCode,
            DocumentCategoryName = rawResult.DocumentCategoryName,
            Warnings = rawResult.Warnings ?? new List<string>(),
            Items = mappedItems
        };

        return ApiResponse<OcrExtractResponse>.Ok(response, ApiMessageHelper.Ocr.ScanSuccess);
    }

    public async Task<ApiResponse<List<MedicalRecordResponse>>> BatchCreateAsync(
        Guid userId,
        Guid petId,
        List<CreateMedicalRecordRequest> items,
        Stream? attachmentStream = null,
        string? attachmentFileName = null,
        string? attachmentContentType = null,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<List<MedicalRecordResponse>>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        if (items is null || items.Count == 0 || items.Count > MaxBatchSize)
        {
            return ApiResponse<List<MedicalRecordResponse>>.Fail(
                ApiMessageHelper.Validation.BatchItemsRequired,
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        foreach (var item in items)
        {
            if (item.RecordTypeId == Guid.Empty)
            {
                return ApiResponse<List<MedicalRecordResponse>>.Fail(
                    ApiMessageHelper.Validation.RecordTypeIdRequired,
                    400,
                    ApiErrorCodeHelper.ValidationError);
            }

            if (string.IsNullOrWhiteSpace(item.Title) || item.Title.Trim().Length > 200)
            {
                return ApiResponse<List<MedicalRecordResponse>>.Fail(
                    ApiMessageHelper.Validation.TitleRequired,
                    400,
                    ApiErrorCodeHelper.ValidationError);
            }

            if (item.EventDate == default)
            {
                return ApiResponse<List<MedicalRecordResponse>>.Fail(
                    ApiMessageHelper.Validation.EventDateRequired,
                    400,
                    ApiErrorCodeHelper.ValidationError);
            }

            if (item.NextDueDate.HasValue && item.NextDueDate.Value < item.EventDate)
            {
                return ApiResponse<List<MedicalRecordResponse>>.Fail(
                    ApiMessageHelper.Validation.NextDueDateBeforeEventDate,
                    400,
                    ApiErrorCodeHelper.ValidationError);
            }
        }

        var distinctTypeIds = items.Select(i => i.RecordTypeId).Distinct().ToList();
        var activeTypes = await _unitOfWork.MedicalRecordTypes.FindAsync(
            t => distinctTypeIds.Contains(t.Id) && t.Status == CatalogStatus.Active,
            ct);

        var typeMap = activeTypes.ToDictionary(t => t.Id);
        if (typeMap.Count != distinctTypeIds.Count)
        {
            return ApiResponse<List<MedicalRecordResponse>>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        string? uploadedAttachmentUrl = null;
        if (attachmentStream is not null)
        {
            uploadedAttachmentUrl = await _fileStorageService.UploadImageAsync(
                attachmentStream,
                attachmentFileName ?? "medical-record.jpg",
                attachmentContentType ?? "image/jpeg",
                AttachmentFolder,
                ct);
        }

        var now = DateTime.UtcNow;
        var createdRecords = new List<MedicalRecord>(items.Count);

        try
        {
            foreach (var item in items)
            {
                var record = new MedicalRecord
                {
                    PetId = petId,
                    RecordTypeId = item.RecordTypeId,
                    Title = item.Title.Trim(),
                    EventDate = item.EventDate,
                    NextDueDate = item.NextDueDate,
                    ClinicName = StringHelper.NormalizeNullable(item.ClinicName),
                    VeterinarianName = StringHelper.NormalizeNullable(item.VeterinarianName),
                    Notes = StringHelper.NormalizeNullable(item.Notes),
                    AttachmentUrl = uploadedAttachmentUrl,
                    Status = RecordStatus.Active,
                    CreatedAt = now
                };

                await _unitOfWork.MedicalRecords.AddAsync(record, ct);
                createdRecords.Add(record);
            }

            await _unitOfWork.SaveChangesAsync(ct);
        }
        catch
        {
            if (!string.IsNullOrWhiteSpace(uploadedAttachmentUrl))
            {
                await _fileStorageService.DeleteFileAsync(uploadedAttachmentUrl, ct);
            }
            throw;
        }

        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        var responses = createdRecords
            .Select(r => r.ToResponse(typeMap[r.RecordTypeId]))
            .ToList();

        return ApiResponse<List<MedicalRecordResponse>>.Created(
            responses,
            ApiMessageHelper.MedicalRecord.BatchCreateSuccess);
    }

    public async Task<ApiResponse<MedicalRecordResponse>> UpdateAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        UpdateMedicalRecordRequest request,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var record = await _unitOfWork.MedicalRecords.GetByIdWithTypeAsync(recordId, petId, ct);
        if (record is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.MedicalRecord.NotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordNotFound);
        }

        if (request.NextDueDate.HasValue && request.NextDueDate.Value < request.EventDate)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Validation.NextDueDateBeforeEventDate,
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var resolvedType = record.RecordType;
        if (request.RecordTypeId != record.RecordTypeId)
        {
            var newType = await _unitOfWork.MedicalRecordTypes.FirstOrDefaultAsync(
                t => t.Id == request.RecordTypeId && t.Status == CatalogStatus.Active,
                ct);

            if (newType is null)
            {
                return ApiResponse<MedicalRecordResponse>.Fail(
                    ApiMessageHelper.Catalog.RecordTypeNotFound,
                    404,
                    ApiErrorCodeHelper.MedicalRecordTypeNotFound);
            }

            record.RecordTypeId = newType.Id;
            record.RecordType = newType;
            resolvedType = newType;
        }

        record.Title = request.Title.Trim();
        record.EventDate = request.EventDate;
        record.NextDueDate = request.NextDueDate;
        record.ClinicName = StringHelper.NormalizeNullable(request.ClinicName);
        record.VeterinarianName = StringHelper.NormalizeNullable(request.VeterinarianName);
        record.Notes = StringHelper.NormalizeNullable(request.Notes);
        record.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.MedicalRecords.Update(record);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse<MedicalRecordResponse>.Ok(
            record.ToResponse(resolvedType),
            ApiMessageHelper.MedicalRecord.UpdateSuccess);
    }

    public async Task<ApiResponse<MedicalRecordAttachmentResponse>> UploadAttachmentAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<MedicalRecordAttachmentResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var record = await _unitOfWork.MedicalRecords.GetByIdWithTypeAsync(recordId, petId, ct);
        if (record is null)
        {
            return ApiResponse<MedicalRecordAttachmentResponse>.Fail(
                ApiMessageHelper.MedicalRecord.NotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordNotFound);
        }

        var oldAttachmentUrl = record.AttachmentUrl;
        var newAttachmentUrl = await _fileStorageService.UploadImageAsync(
            fileStream,
            fileName,
            contentType,
            AttachmentFolder,
            ct);

        record.AttachmentUrl = newAttachmentUrl;
        record.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.MedicalRecords.Update(record);
        await _unitOfWork.SaveChangesAsync(ct);

        if (!string.IsNullOrWhiteSpace(oldAttachmentUrl))
        {
            var isSharedWithAnotherRecord = await _unitOfWork.MedicalRecords.AnyAsync(
                r => r.Id != recordId && r.AttachmentUrl == oldAttachmentUrl,
                ct);

            if (!isSharedWithAnotherRecord)
            {
                await _fileStorageService.DeleteFileAsync(oldAttachmentUrl, ct);
            }
        }

        return ApiResponse<MedicalRecordAttachmentResponse>.Ok(
            new MedicalRecordAttachmentResponse { AttachmentUrl = newAttachmentUrl },
            ApiMessageHelper.MedicalRecord.UploadAttachmentSuccess);
    }

    public async Task<ApiResponse<MedicalRecordResponse>> ToggleCompleteAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var record = await _unitOfWork.MedicalRecords.GetByIdWithTypeAsync(recordId, petId, ct);
        if (record is null)
        {
            return ApiResponse<MedicalRecordResponse>.Fail(
                ApiMessageHelper.MedicalRecord.NotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordNotFound);
        }

        var now = DateTime.UtcNow;
        record.IsCompleted = !record.IsCompleted;
        record.CompletedAt = record.IsCompleted ? now : null;
        record.UpdatedAt = now;

        _unitOfWork.MedicalRecords.Update(record);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse<MedicalRecordResponse>.Ok(
            record.ToResponse(),
            record.IsCompleted
                ? "Đã đánh dấu hoàn thành mốc y tế."
                : "Đã chuyển mốc y tế về trạng thái sắp tới.");
    }

    public async Task<ApiResponse> DeleteAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var record = await _unitOfWork.MedicalRecords.GetByIdWithTypeAsync(recordId, petId, ct);
        if (record is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.MedicalRecord.NotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordNotFound);
        }

        var now = DateTime.UtcNow;
        record.Status = RecordStatus.Deleted;
        record.DeletedAt = now;
        record.UpdatedAt = now;

        _unitOfWork.MedicalRecords.Update(record);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse.Ok(ApiMessageHelper.MedicalRecord.DeleteSuccess);
    }
}
