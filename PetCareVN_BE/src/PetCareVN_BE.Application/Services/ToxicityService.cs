using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Toxicity;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class ToxicityService : IToxicityService
{
    private const string DataVersionKey = "TOXICITY_DATA_VERSION";
    private static readonly Regex CodePattern = new("^[A-Z0-9_]{2,60}$", RegexOptions.Compiled);
    private static readonly HashSet<string> AllowedCategories = new(StringComparer.OrdinalIgnoreCase) { "FOOD", "PLANT", "OTHER" };
    private static readonly HashSet<string> AllowedRisks = new(StringComparer.OrdinalIgnoreCase) { "SAFE", "CAUTION", "TOXIC" };

    private readonly IUnitOfWork _unitOfWork;

    public ToxicityService(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public async Task<ApiResponse<ToxicitySyncResponse>> SyncAsync(int clientVersion, CancellationToken ct = default)
    {
        var serverVersion = await GetCurrentVersionAsync(ct);
        if (clientVersion >= serverVersion && serverVersion > 0)
        {
            return ApiResponse<ToxicitySyncResponse>.Ok(
                new ToxicitySyncResponse
                {
                    ServerVersion = serverVersion,
                    HasUpdate = false,
                    Items = new List<ToxicityItemResponse>()
                },
                "Dữ liệu tra cứu đã là phiên bản mới nhất.");
        }

        var items = await _unitOfWork.ToxicityItems.FindAsync(x => x.IsActive, ct);
        var mapped = items
            .OrderBy(x => x.DisplayOrder)
            .ThenBy(x => x.NameVi)
            .Select(Map)
            .ToList();

        return ApiResponse<ToxicitySyncResponse>.Ok(
            new ToxicitySyncResponse
            {
                ServerVersion = serverVersion,
                HasUpdate = true,
                Items = mapped
            },
            "Đồng bộ dữ liệu tra cứu thành công.");
    }

    public async Task<ApiResponse<List<ToxicityItemResponse>>> SearchAsync(
        string? q,
        string? category,
        string? species,
        string? riskLevel,
        CancellationToken ct = default)
    {
        var all = await _unitOfWork.ToxicityItems.FindAsync(x => x.IsActive, ct);
        IEnumerable<ToxicityItem> query = all;

        if (!string.IsNullOrWhiteSpace(category))
        {
            var cat = category.Trim().ToUpperInvariant();
            query = query.Where(x => x.Category.Equals(cat, StringComparison.OrdinalIgnoreCase));
        }

        if (!string.IsNullOrWhiteSpace(riskLevel))
        {
            var risk = riskLevel.Trim().ToUpperInvariant();
            var sp = (species ?? string.Empty).Trim().ToUpperInvariant();
            query = sp switch
            {
                "DOG" => query.Where(x => x.DogRiskLevel.Equals(risk, StringComparison.OrdinalIgnoreCase)),
                "CAT" => query.Where(x => x.CatRiskLevel.Equals(risk, StringComparison.OrdinalIgnoreCase)),
                _ => query.Where(x =>
                    x.DogRiskLevel.Equals(risk, StringComparison.OrdinalIgnoreCase) ||
                    x.CatRiskLevel.Equals(risk, StringComparison.OrdinalIgnoreCase))
            };
        }

        if (!string.IsNullOrWhiteSpace(q))
        {
            var needle = NormalizeText(q);
            query = query.Where(x =>
                NormalizeText(x.NameVi).Contains(needle) ||
                NormalizeText(x.NameEn).Contains(needle) ||
                NormalizeText(x.Aliases ?? string.Empty).Contains(needle));
        }

        var result = query
            .OrderBy(x => x.DisplayOrder)
            .ThenBy(x => x.NameVi)
            .Select(Map)
            .ToList();

        return ApiResponse<List<ToxicityItemResponse>>.Ok(result, "Tra cứu thành công.");
    }

    public async Task<ApiResponse<List<ToxicityItemResponse>>> AdminGetAllAsync(CancellationToken ct = default)
    {
        var all = await _unitOfWork.ToxicityItems.GetAllAsync(ct);
        var mapped = all
            .OrderBy(x => x.DisplayOrder)
            .ThenBy(x => x.NameVi)
            .Select(Map)
            .ToList();

        return ApiResponse<List<ToxicityItemResponse>>.Ok(mapped, "Lấy danh sách thực phẩm/cây trồng thành công.");
    }

    public async Task<ApiResponse<ToxicityItemResponse>> AdminCreateAsync(
        UpsertToxicityItemRequest request,
        CancellationToken ct = default)
    {
        var error = Validate(request, out var code, out var cat, out var dogRisk, out var catRisk);
        if (error is not null)
            return ApiResponse<ToxicityItemResponse>.Fail(error, 400, ApiErrorCodeHelper.ValidationError);

        if (await _unitOfWork.ToxicityItems.AnyAsync(x => x.Code == code, ct))
            return ApiResponse<ToxicityItemResponse>.Fail($"Mã \"{code}\" đã tồn tại.", 409, ApiErrorCodeHelper.Conflict);

        var entity = new ToxicityItem
        {
            Code = code,
            NameVi = request.NameVi.Trim(),
            NameEn = request.NameEn.Trim(),
            Aliases = StringHelper.NormalizeNullable(request.Aliases),
            Category = cat,
            DogRiskLevel = dogRisk,
            CatRiskLevel = catRisk,
            Summary = request.Summary.Trim(),
            ToxicMechanism = StringHelper.NormalizeNullable(request.ToxicMechanism),
            Symptoms = StringHelper.NormalizeNullable(request.Symptoms),
            FirstAidSteps = StringHelper.NormalizeNullable(request.FirstAidSteps),
            ImageUrl = StringHelper.NormalizeNullable(request.ImageUrl),
            DisplayOrder = request.DisplayOrder,
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.ToxicityItems.AddAsync(entity, ct);
        await BumpVersionAsync(ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<ToxicityItemResponse>.Created(Map(entity), "Thêm mục tra cứu thành công.");
    }

    public async Task<ApiResponse<ToxicityItemResponse>> AdminUpdateAsync(
        Guid id,
        UpsertToxicityItemRequest request,
        CancellationToken ct = default)
    {
        var entity = await _unitOfWork.ToxicityItems.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse<ToxicityItemResponse>.Fail("Không tìm thấy mục tra cứu.", 404, ApiErrorCodeHelper.NotFound);

        var error = Validate(request, out var code, out var cat, out var dogRisk, out var catRisk);
        if (error is not null)
            return ApiResponse<ToxicityItemResponse>.Fail(error, 400, ApiErrorCodeHelper.ValidationError);

        if (await _unitOfWork.ToxicityItems.AnyAsync(x => x.Code == code && x.Id != id, ct))
            return ApiResponse<ToxicityItemResponse>.Fail($"Mã \"{code}\" đã tồn tại.", 409, ApiErrorCodeHelper.Conflict);

        entity.Code = code;
        entity.NameVi = request.NameVi.Trim();
        entity.NameEn = request.NameEn.Trim();
        entity.Aliases = StringHelper.NormalizeNullable(request.Aliases);
        entity.Category = cat;
        entity.DogRiskLevel = dogRisk;
        entity.CatRiskLevel = catRisk;
        entity.Summary = request.Summary.Trim();
        entity.ToxicMechanism = StringHelper.NormalizeNullable(request.ToxicMechanism);
        entity.Symptoms = StringHelper.NormalizeNullable(request.Symptoms);
        entity.FirstAidSteps = StringHelper.NormalizeNullable(request.FirstAidSteps);
        entity.ImageUrl = StringHelper.NormalizeNullable(request.ImageUrl);
        entity.DisplayOrder = request.DisplayOrder;
        entity.IsActive = request.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.ToxicityItems.Update(entity);
        await BumpVersionAsync(ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<ToxicityItemResponse>.Ok(Map(entity), "Cập nhật mục tra cứu thành công.");
    }

    public async Task<ApiResponse<ToxicityItemResponse>> AdminToggleActiveAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.ToxicityItems.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse<ToxicityItemResponse>.Fail("Không tìm thấy mục tra cứu.", 404, ApiErrorCodeHelper.NotFound);

        entity.IsActive = !entity.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.ToxicityItems.Update(entity);
        await BumpVersionAsync(ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<ToxicityItemResponse>.Ok(Map(entity), entity.IsActive ? "Đã bật hiển thị." : "Đã tắt hiển thị.");
    }

    public async Task<ApiResponse> AdminDeleteAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.ToxicityItems.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse.Fail("Không tìm thấy mục tra cứu.", 404, ApiErrorCodeHelper.NotFound);

        _unitOfWork.ToxicityItems.Delete(entity);
        await BumpVersionAsync(ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse.Ok("Đã xóa mục tra cứu.");
    }

    private async Task<int> GetCurrentVersionAsync(CancellationToken ct)
    {
        var meta = await _unitOfWork.SystemMeta.FirstOrDefaultAsync(x => x.Key == DataVersionKey, ct);
        return int.TryParse(meta?.Value, out var v) ? v : 1;
    }

    private async Task BumpVersionAsync(CancellationToken ct)
    {
        var meta = await _unitOfWork.SystemMeta.FirstOrDefaultAsync(x => x.Key == DataVersionKey, ct);
        if (meta is null)
        {
            await _unitOfWork.SystemMeta.AddAsync(new SystemMeta
            {
                Key = DataVersionKey,
                Value = "2",
                CreatedAt = DateTime.UtcNow
            }, ct);
            return;
        }

        var next = (int.TryParse(meta.Value, out var v) ? v : 1) + 1;
        meta.Value = next.ToString(CultureInfo.InvariantCulture);
        meta.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.SystemMeta.Update(meta);
    }

    private static string? Validate(
        UpsertToxicityItemRequest req,
        out string code,
        out string cat,
        out string dogRisk,
        out string catRisk)
    {
        code = (req.Code ?? string.Empty).Trim().ToUpperInvariant();
        cat = (req.Category ?? "FOOD").Trim().ToUpperInvariant();
        dogRisk = (req.DogRiskLevel ?? "SAFE").Trim().ToUpperInvariant();
        catRisk = (req.CatRiskLevel ?? "SAFE").Trim().ToUpperInvariant();

        if (!CodePattern.IsMatch(code))
            return "Mã chỉ gồm chữ IN HOA, số và dấu gạch dưới (_), độ dài 2–60 ký tự.";
        if (string.IsNullOrWhiteSpace(req.NameVi) || string.IsNullOrWhiteSpace(req.NameEn))
            return "Vui lòng nhập đầy đủ Tên tiếng Việt và Tên tiếng Anh.";
        if (string.IsNullOrWhiteSpace(req.Summary))
            return "Vui lòng nhập mô tả ngắn gọn.";
        if (!AllowedCategories.Contains(cat))
            return "Nhóm phải là FOOD, PLANT hoặc OTHER.";
        if (!AllowedRisks.Contains(dogRisk) || !AllowedRisks.Contains(catRisk))
            return "Mức độ rủi ro phải là SAFE, CAUTION hoặc TOXIC.";

        return null;
    }

    private static string NormalizeText(string input)
    {
        var lower = input.Trim().ToLowerInvariant().Replace('đ', 'd');
        var decomposed = lower.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder(decomposed.Length);
        foreach (var ch in decomposed)
        {
            if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark)
                sb.Append(ch);
        }
        return sb.ToString().Normalize(NormalizationForm.FormC);
    }

    private static ToxicityItemResponse Map(ToxicityItem x) => new()
    {
        Id = x.Id,
        Code = x.Code,
        NameVi = x.NameVi,
        NameEn = x.NameEn,
        Aliases = x.Aliases,
        Category = x.Category,
        DogRiskLevel = x.DogRiskLevel,
        CatRiskLevel = x.CatRiskLevel,
        Summary = x.Summary,
        ToxicMechanism = x.ToxicMechanism,
        Symptoms = x.Symptoms,
        FirstAidSteps = x.FirstAidSteps,
        ImageUrl = x.ImageUrl,
        DisplayOrder = x.DisplayOrder,
        IsActive = x.IsActive,
        CreatedAt = x.CreatedAt,
        UpdatedAt = x.UpdatedAt
    };
}
