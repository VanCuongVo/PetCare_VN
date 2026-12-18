using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Requests;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class OcrConfigurationService : IOcrConfigurationService
{
    private readonly IUnitOfWork _unitOfWork;

    public OcrConfigurationService(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public async Task<ApiResponse<List<OcrConfigurationResponse>>> GetAllAsync(CancellationToken ct = default)
    {
        var items = await _unitOfWork.OcrConfigurations.GetAllAsync(ct);
        var ordered = items
            .OrderByDescending(x => x.IsActive)
            .ThenByDescending(x => x.UpdatedAt ?? x.CreatedAt)
            .Select(ToResponse)
            .ToList();

        return ApiResponse<List<OcrConfigurationResponse>>.Ok(
            ordered,
            "Lấy danh sách cấu hình OCR thành công.");
    }

    public async Task<ApiResponse<OcrConfigurationResponse>> GetActiveAsync(CancellationToken ct = default)
    {
        var active = await _unitOfWork.OcrConfigurations.FirstOrDefaultAsync(x => x.IsActive, ct);
        if (active is null)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Chưa có cấu hình OCR nào đang được kích hoạt.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        return ApiResponse<OcrConfigurationResponse>.Ok(
            ToResponse(active),
            "Lấy cấu hình OCR đang áp dụng thành công.");
    }

    public async Task<ApiResponse<OcrConfigurationResponse>> CreateAsync(
        CreateOcrConfigurationRequest request,
        CancellationToken ct = default)
    {
        if (request.LowConfidenceThreshold > request.ConfidenceThreshold)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Ngưỡng cảnh báo thấp không được lớn hơn ngưỡng độ tin cậy tối thiểu.",
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var normalizedName = request.Name.Trim();
        var exists = await _unitOfWork.OcrConfigurations.AnyAsync(
            x => x.Name.ToLower() == normalizedName.ToLower(),
            ct);
        if (exists)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Tên cấu hình OCR đã tồn tại.",
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var existingList = await _unitOfWork.OcrConfigurations.GetAllAsync(ct);
        var shouldActivate = request.IsActive || existingList.Count == 0;

        if (shouldActivate)
        {
            foreach (var item in existingList.Where(x => x.IsActive))
            {
                item.IsActive = false;
                item.UpdatedAt = DateTime.UtcNow;
                _unitOfWork.OcrConfigurations.Update(item);
            }
        }

        var now = DateTime.UtcNow;
        var entity = new OcrConfiguration
        {
            Name = normalizedName,
            Provider = string.IsNullOrWhiteSpace(request.Provider) ? "Gemini" : request.Provider.Trim(),
            Model = request.Model.Trim(),
            ApiKey = string.IsNullOrWhiteSpace(request.ApiKey) ? null : request.ApiKey.Trim(),
            Temperature = Math.Round(request.Temperature, 2),
            ConfidenceThreshold = Math.Round(request.ConfidenceThreshold, 2),
            LowConfidenceThreshold = Math.Round(request.LowConfidenceThreshold, 2),
            MaxImageSizeMb = request.MaxImageSizeMb,
            MaxItemsPerScan = request.MaxItemsPerScan,
            TimeoutSeconds = request.TimeoutSeconds,
            CustomPromptNotes = string.IsNullOrWhiteSpace(request.CustomPromptNotes)
                ? null
                : request.CustomPromptNotes.Trim(),
            IsActive = shouldActivate,
            CreatedAt = now,
            UpdatedAt = now
        };

        await _unitOfWork.OcrConfigurations.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrConfigurationResponse>.Created(
            ToResponse(entity),
            "Tạo cấu hình OCR thành công.");
    }

    public async Task<ApiResponse<OcrConfigurationResponse>> UpdateAsync(
        Guid id,
        UpdateOcrConfigurationRequest request,
        CancellationToken ct = default)
    {
        if (request.LowConfidenceThreshold > request.ConfidenceThreshold)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Ngưỡng cảnh báo thấp không được lớn hơn ngưỡng độ tin cậy tối thiểu.",
                400,
                ApiErrorCodeHelper.ValidationError);
        }

        var entity = await _unitOfWork.OcrConfigurations.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Không tìm thấy cấu hình OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        var normalizedName = request.Name.Trim();
        var duplicateName = await _unitOfWork.OcrConfigurations.AnyAsync(
            x => x.Id != id && x.Name.ToLower() == normalizedName.ToLower(),
            ct);
        if (duplicateName)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Tên cấu hình OCR đã tồn tại.",
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var now = DateTime.UtcNow;
        if (request.IsActive && !entity.IsActive)
        {
            var others = await _unitOfWork.OcrConfigurations.FindAsync(x => x.IsActive && x.Id != id, ct);
            foreach (var other in others)
            {
                other.IsActive = false;
                other.UpdatedAt = now;
                _unitOfWork.OcrConfigurations.Update(other);
            }
        }

        entity.Name = normalizedName;
        entity.Provider = string.IsNullOrWhiteSpace(request.Provider) ? "Gemini" : request.Provider.Trim();
        entity.Model = request.Model.Trim();
        if (request.ClearApiKey)
        {
            entity.ApiKey = null;
        }
        else if (!string.IsNullOrWhiteSpace(request.ApiKey))
        {
            entity.ApiKey = request.ApiKey.Trim();
        }
        entity.Temperature = Math.Round(request.Temperature, 2);
        entity.ConfidenceThreshold = Math.Round(request.ConfidenceThreshold, 2);
        entity.LowConfidenceThreshold = Math.Round(request.LowConfidenceThreshold, 2);
        entity.MaxImageSizeMb = request.MaxImageSizeMb;
        entity.MaxItemsPerScan = request.MaxItemsPerScan;
        entity.TimeoutSeconds = request.TimeoutSeconds;
        entity.CustomPromptNotes = string.IsNullOrWhiteSpace(request.CustomPromptNotes)
            ? null
            : request.CustomPromptNotes.Trim();
        entity.IsActive = request.IsActive;
        entity.UpdatedAt = now;

        _unitOfWork.OcrConfigurations.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrConfigurationResponse>.Ok(
            ToResponse(entity),
            "Cập nhật cấu hình OCR thành công.");
    }

    public async Task<ApiResponse<OcrConfigurationResponse>> ActivateAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrConfigurations.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse<OcrConfigurationResponse>.Fail(
                "Không tìm thấy cấu hình OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        var now = DateTime.UtcNow;
        var all = await _unitOfWork.OcrConfigurations.GetAllAsync(ct);
        foreach (var item in all)
        {
            var nextActive = item.Id == id;
            if (item.IsActive != nextActive)
            {
                item.IsActive = nextActive;
                item.UpdatedAt = now;
                _unitOfWork.OcrConfigurations.Update(item);
            }
        }

        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<OcrConfigurationResponse>.Ok(
            ToResponse(entity),
            $"Đã kích hoạt cấu hình \"{entity.Name}\" cho hệ thống quét OCR.");
    }

    public async Task<ApiResponse> DeleteAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.OcrConfigurations.GetByIdAsync(id, ct);
        if (entity is null)
        {
            return ApiResponse.Fail(
                "Không tìm thấy cấu hình OCR.",
                404,
                ApiErrorCodeHelper.NotFound);
        }

        if (entity.IsActive)
        {
            return ApiResponse.Fail(
                "Không thể xóa cấu hình OCR đang được kích hoạt. Hãy kích hoạt cấu hình khác trước khi xóa.",
                409,
                ApiErrorCodeHelper.Conflict);
        }

        _unitOfWork.OcrConfigurations.Delete(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse.Ok("Đã xóa cấu hình OCR thành công.");
    }

    private static OcrConfigurationResponse ToResponse(OcrConfiguration entity) => new()
    {
        Id = entity.Id,
        Name = entity.Name,
        Provider = entity.Provider,
        Model = entity.Model,
        HasApiKey = !string.IsNullOrWhiteSpace(entity.ApiKey),
        ApiKeyMasked = MaskApiKey(entity.ApiKey),
        Temperature = entity.Temperature,
        ConfidenceThreshold = entity.ConfidenceThreshold,
        LowConfidenceThreshold = entity.LowConfidenceThreshold,
        MaxImageSizeMb = entity.MaxImageSizeMb,
        MaxItemsPerScan = entity.MaxItemsPerScan,
        TimeoutSeconds = entity.TimeoutSeconds,
        CustomPromptNotes = entity.CustomPromptNotes,
        IsActive = entity.IsActive,
        CreatedAt = entity.CreatedAt,
        UpdatedAt = entity.UpdatedAt
    };

    private static string? MaskApiKey(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var trimmed = raw.Trim();
        if (trimmed.Length <= 8) return "********";
        return $"{trimmed[..4]}••••••••{trimmed[^4..]}";
    }
}
