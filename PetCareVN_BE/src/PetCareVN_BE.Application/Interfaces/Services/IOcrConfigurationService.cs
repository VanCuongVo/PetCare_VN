using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Requests;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Responses;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IOcrConfigurationService
{
    Task<ApiResponse<List<OcrConfigurationResponse>>> GetAllAsync(CancellationToken ct = default);
    Task<ApiResponse<OcrConfigurationResponse>> GetActiveAsync(CancellationToken ct = default);
    Task<ApiResponse<OcrConfigurationResponse>> CreateAsync(CreateOcrConfigurationRequest request, CancellationToken ct = default);
    Task<ApiResponse<OcrConfigurationResponse>> UpdateAsync(Guid id, UpdateOcrConfigurationRequest request, CancellationToken ct = default);
    Task<ApiResponse<OcrConfigurationResponse>> ActivateAsync(Guid id, CancellationToken ct = default);
    Task<ApiResponse> DeleteAsync(Guid id, CancellationToken ct = default);
}
