using System.Text.RegularExpressions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Requests;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class OcrDocumentCategoryService : IOcrDocumentCategoryService
{
    private static readonly Regex CodePattern = new("^[A-Z0-9_]{2,60}$", RegexOptions.Compiled);
    private readonly IUnitOfWork _unitOfWork;

    public OcrDocumentCategoryService(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public async Task<ApiResponse<List<OcrDocumentCategoryResponse>>> GetAllAsync(CancellationToken ct = default)
    {
        var items = await _unitOfWork.OcrDocumentCategories.GetAllAsync(ct);
        var ordered = items
            .OrderBy(x => x.DisplayOrder)
            .ThenBy(x => x.Name)
            .Select(Map)
            .ToList();

        return ApiResponse<List<OcrDocumentCategoryResponse>>.Ok(
            ordered,
            "Lấy danh sách phân loại ảnh OCR thành công.");
    }

    public async Task<ApiResponse<OcrDocumentCategoryResponse>> CreateAsync(
        CreateOcrDocumentCategoryRequest request,
        CancellationToken ct = default)
    {
        var normalizedCode = (request.Code ?? string.Empty).Trim().ToUpperInvariant();
        var normalizedName = (request.Name ?? string.Empty).Trim();

        var validationError = Validate(normalizedCode, normalizedName, request.Description);
        if (validationError is not null)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                validationError,
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var exists = await _unitOfWork.OcrDocumentCategories.AnyAsync(x => x.Code == normalizedCode, ct);
        if (exists)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                $"Mã phân loại \"{normalizedCode}\" đã tồn tại.",
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var entity = new OcrDocumentCategory
        {
            Code = normalizedCode,
            Name = normalizedName,
            Description = StringHelper.NormalizeNullable(request.Description),
            IsAllowed = request.IsAllowed,
            DisplayOrder = request.DisplayOrder,
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.OcrDocumentCategories.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrDocumentCategoryResponse>.Created(
            Map(entity),
            "Tạo phân loại ảnh OCR thành công.");
    }

    public async Task<ApiResponse<OcrDocumentCategoryResponse>> UpdateAsync(
        Guid id,
        UpdateOcrDocumentCategoryRequest request,
        CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrDocumentCategories.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                "Không tìm thấy phân loại ảnh OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        var normalizedCode = (request.Code ?? string.Empty).Trim().ToUpperInvariant();
        var normalizedName = (request.Name ?? string.Empty).Trim();

        var validationError = Validate(normalizedCode, normalizedName, request.Description);
        if (validationError is not null)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                validationError,
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var duplicate = await _unitOfWork.OcrDocumentCategories.AnyAsync(
            x => x.Code == normalizedCode && x.Id != id,
            ct);
        if (duplicate)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                $"Mã phân loại \"{normalizedCode}\" đã tồn tại.",
                409,
                ApiErrorCodeHelper.Conflict);
        }

        entity.Code = normalizedCode;
        entity.Name = normalizedName;
        entity.Description = StringHelper.NormalizeNullable(request.Description);
        entity.IsAllowed = request.IsAllowed;
        entity.DisplayOrder = request.DisplayOrder;
        entity.IsActive = request.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.OcrDocumentCategories.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrDocumentCategoryResponse>.Ok(
            Map(entity),
            "Cập nhật phân loại ảnh OCR thành công.");
    }

    public async Task<ApiResponse<OcrDocumentCategoryResponse>> ToggleActiveAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrDocumentCategories.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                "Không tìm thấy phân loại ảnh OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        entity.IsActive = !entity.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.OcrDocumentCategories.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrDocumentCategoryResponse>.Ok(
            Map(entity),
            entity.IsActive ? "Đã bật phân loại ảnh OCR." : "Đã tắt phân loại ảnh OCR.");
    }

    public async Task<ApiResponse<OcrDocumentCategoryResponse>> ToggleAllowedAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrDocumentCategories.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse<OcrDocumentCategoryResponse>.Fail(
                "Không tìm thấy phân loại ảnh OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        entity.IsAllowed = !entity.IsAllowed;
        entity.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.OcrDocumentCategories.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrDocumentCategoryResponse>.Ok(
            Map(entity),
            entity.IsAllowed
                ? "Đã chuyển sang CHO PHÉP quét OCR."
                : "Đã chuyển sang CHẶN khi quét OCR.");
    }

    public async Task<ApiResponse> DeleteAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrDocumentCategories.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse.Fail(
                "Không tìm thấy phân loại ảnh OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        _unitOfWork.OcrDocumentCategories.Delete(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse.Ok("Đã xóa phân loại ảnh OCR.");
    }

    private static string? Validate(string code, string name, string? description)
    {
        if (!CodePattern.IsMatch(code))
        {
            return "Mã phân loại chỉ gồm chữ IN HOA, số và dấu gạch dưới (_), độ dài 2–60 ký tự.";
        }

        if (string.IsNullOrWhiteSpace(name) || name.Length > 150)
        {
            return "Tên phân loại không được để trống và tối đa 150 ký tự.";
        }

        if (!string.IsNullOrWhiteSpace(description) && description.Trim().Length > 500)
        {
            return "Mô tả hướng dẫn AI tối đa 500 ký tự.";
        }

        return null;
    }

    private static OcrDocumentCategoryResponse Map(OcrDocumentCategory x) => new()
    {
        Id = x.Id,
        Code = x.Code,
        Name = x.Name,
        Description = x.Description,
        IsAllowed = x.IsAllowed,
        DisplayOrder = x.DisplayOrder,
        IsActive = x.IsActive,
        CreatedAt = x.CreatedAt,
        UpdatedAt = x.UpdatedAt
    };
}
