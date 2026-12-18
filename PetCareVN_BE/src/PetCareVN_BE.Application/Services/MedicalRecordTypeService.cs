using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class MedicalRecordTypeService : IMedicalRecordTypeService
{
    private const string ActiveRecordTypesCacheKey = "catalog:medical-record-types:active";
    private static readonly TimeSpan CatalogCacheTtl = TimeSpan.FromMinutes(30);

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICacheService _cacheService;

    public MedicalRecordTypeService(IUnitOfWork unitOfWork, ICacheService cacheService)
    {
        _unitOfWork = unitOfWork;
        _cacheService = cacheService;
    }

    public async Task<ApiResponse<List<MedicalRecordTypeResponse>>> GetActiveTypesAsync(CancellationToken ct = default)
    {
        var cached = await _cacheService.GetAsync<List<MedicalRecordTypeResponse>>(ActiveRecordTypesCacheKey, ct);
        if (cached is not null)
        {
            return ApiResponse<List<MedicalRecordTypeResponse>>.Ok(cached, ApiMessageHelper.Catalog.GetRecordTypesSuccess);
        }

        var types = await _unitOfWork.MedicalRecordTypes.FindAsync(t => t.Status == CatalogStatus.Active, ct);
        var result = types
            .OrderBy(t => t.DisplayOrder)
            .ThenBy(t => t.Name)
            .Select(t => t.ToResponse())
            .ToList();

        await _cacheService.SetAsync(ActiveRecordTypesCacheKey, result, CatalogCacheTtl, ct);
        return ApiResponse<List<MedicalRecordTypeResponse>>.Ok(result, ApiMessageHelper.Catalog.GetRecordTypesSuccess);
    }

    public async Task<ApiResponse<List<MedicalRecordTypeResponse>>> GetAdminTypesAsync(
        CatalogStatus? status = null,
        CancellationToken ct = default)
    {
        var types = status.HasValue
            ? await _unitOfWork.MedicalRecordTypes.FindAsync(t => t.Status == status.Value, ct)
            : await _unitOfWork.MedicalRecordTypes.FindAsync(t => t.Status != CatalogStatus.Deleted, ct);

        var result = types
            .OrderBy(t => t.DisplayOrder)
            .ThenBy(t => t.Name)
            .Select(t => t.ToResponse())
            .ToList();

        return ApiResponse<List<MedicalRecordTypeResponse>>.Ok(result, ApiMessageHelper.Catalog.GetRecordTypesSuccess);
    }

    public async Task<ApiResponse<MedicalRecordTypeResponse>> CreateTypeAsync(
        CreateMedicalRecordTypeRequest request,
        CancellationToken ct = default)
    {
        var normalizedCode = StringHelper.NormalizeCode(request.Code);
        var normalizedName = request.Name.Trim();

        if (await _unitOfWork.MedicalRecordTypes.AnyAsync(t => t.Code == normalizedCode, ct))
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeCodeAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        if (await _unitOfWork.MedicalRecordTypes.AnyAsync(t => t.Name.ToLower() == normalizedName.ToLower(), ct))
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var recordType = new MedicalRecordType
        {
            Code = normalizedCode,
            Name = normalizedName,
            IconUrl = StringHelper.NormalizeNullable(request.IconUrl),
            ColorHex = NormalizeColorHex(request.ColorHex),
            DisplayOrder = request.DisplayOrder,
            Status = CatalogStatus.Active,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.MedicalRecordTypes.AddAsync(recordType, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        await _cacheService.RemoveAsync(ActiveRecordTypesCacheKey, ct);

        return ApiResponse<MedicalRecordTypeResponse>.Created(
            recordType.ToResponse(),
            ApiMessageHelper.Catalog.CreateRecordTypeSuccess);
    }

    public async Task<ApiResponse<MedicalRecordTypeResponse>> UpdateTypeAsync(
        Guid typeId,
        UpdateMedicalRecordTypeRequest request,
        CancellationToken ct = default)
    {
        var recordType = await _unitOfWork.MedicalRecordTypes.GetByIdAsync(typeId, ct);
        if (recordType is null)
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        var normalizedCode = StringHelper.NormalizeCode(request.Code);
        var normalizedName = request.Name.Trim();

        if (await _unitOfWork.MedicalRecordTypes.AnyAsync(t => t.Id != typeId && t.Code == normalizedCode, ct))
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeCodeAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        if (await _unitOfWork.MedicalRecordTypes.AnyAsync(t => t.Id != typeId && t.Name.ToLower() == normalizedName.ToLower(), ct))
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        recordType.Code = normalizedCode;
        recordType.Name = normalizedName;
        recordType.IconUrl = StringHelper.NormalizeNullable(request.IconUrl);
        recordType.ColorHex = NormalizeColorHex(request.ColorHex);
        recordType.DisplayOrder = request.DisplayOrder;
        recordType.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.MedicalRecordTypes.Update(recordType);
        await _unitOfWork.SaveChangesAsync(ct);
        await _cacheService.RemoveAsync(ActiveRecordTypesCacheKey, ct);

        return ApiResponse<MedicalRecordTypeResponse>.Ok(
            recordType.ToResponse(),
            ApiMessageHelper.Catalog.UpdateRecordTypeSuccess);
    }

    public async Task<ApiResponse<MedicalRecordTypeResponse>> UpdateTypeStatusAsync(
        Guid typeId,
        UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var recordType = await _unitOfWork.MedicalRecordTypes.GetByIdAsync(typeId, ct);
        if (recordType is null)
        {
            return ApiResponse<MedicalRecordTypeResponse>.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        recordType.Status = request.Status;
        recordType.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.MedicalRecordTypes.Update(recordType);
        await _unitOfWork.SaveChangesAsync(ct);
        await _cacheService.RemoveAsync(ActiveRecordTypesCacheKey, ct);

        return ApiResponse<MedicalRecordTypeResponse>.Ok(
            recordType.ToResponse(),
            ApiMessageHelper.Catalog.UpdateRecordTypeStatusSuccess);
    }

    public async Task<ApiResponse> DeleteTypeAsync(Guid typeId, CancellationToken ct = default)
    {
        var recordType = await _unitOfWork.MedicalRecordTypes.GetByIdAsync(typeId, ct);
        if (recordType is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.RecordTypeNotFound,
                404,
                ApiErrorCodeHelper.MedicalRecordTypeNotFound);
        }

        if (await _unitOfWork.MedicalRecords.AnyAsync(r => r.RecordTypeId == typeId, ct))
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.RecordTypeInUse,
                409,
                ApiErrorCodeHelper.CatalogInUse);
        }

        _unitOfWork.MedicalRecordTypes.Delete(recordType);
        await _unitOfWork.SaveChangesAsync(ct);
        await _cacheService.RemoveAsync(ActiveRecordTypesCacheKey, ct);

        return ApiResponse.Ok(ApiMessageHelper.Catalog.DeleteRecordTypeSuccess);
    }

    private static string? NormalizeColorHex(string? colorHex)
    {
        var normalized = StringHelper.NormalizeNullable(colorHex);
        return normalized?.ToUpperInvariant();
    }
}
