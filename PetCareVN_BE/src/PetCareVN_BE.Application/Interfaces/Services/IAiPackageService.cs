using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.AiPackages;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IAiPackageService
{
    Task<ApiResponse<List<AiPackageResponse>>> GetActivePackagesAsync(CancellationToken ct = default);
    Task<ApiResponse<AiPackageOrderResponse>> CreateOrderAsync(Guid userId, CreateAiOrderRequest request, CancellationToken ct = default);
    Task<ApiResponse<List<AiPackageOrderResponse>>> GetMyOrdersAsync(Guid userId, CancellationToken ct = default);

    Task<ApiResponse<List<AiPackageResponse>>> AdminGetAllPackagesAsync(CancellationToken ct = default);
    Task<ApiResponse<AiPackageResponse>> AdminCreatePackageAsync(UpsertAiPackageRequest request, CancellationToken ct = default);
    Task<ApiResponse<AiPackageResponse>> AdminUpdatePackageAsync(Guid id, UpsertAiPackageRequest request, CancellationToken ct = default);
    Task<ApiResponse<AiPackageResponse>> AdminTogglePackageActiveAsync(Guid id, CancellationToken ct = default);
    Task<ApiResponse> AdminDeletePackageAsync(Guid id, CancellationToken ct = default);

    Task<ApiResponse<List<AiPackageOrderResponse>>> AdminGetOrdersAsync(string? status, CancellationToken ct = default);
    Task<ApiResponse<AiPackageOrderResponse>> AdminApproveOrderAsync(Guid orderId, CancellationToken ct = default);
    Task<ApiResponse<AiPackageOrderResponse>> AdminCancelOrderAsync(Guid orderId, CancellationToken ct = default);
}
