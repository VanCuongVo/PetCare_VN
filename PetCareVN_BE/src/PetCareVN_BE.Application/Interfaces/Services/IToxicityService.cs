using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Toxicity;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IToxicityService
{
    Task<ApiResponse<ToxicitySyncResponse>> SyncAsync(int clientVersion, CancellationToken ct = default);
    Task<ApiResponse<List<ToxicityItemResponse>>> SearchAsync(string? q, string? category, string? species, string? riskLevel, CancellationToken ct = default);
    Task<ApiResponse<List<ToxicityItemResponse>>> AdminGetAllAsync(CancellationToken ct = default);
    Task<ApiResponse<ToxicityItemResponse>> AdminCreateAsync(UpsertToxicityItemRequest request, CancellationToken ct = default);
    Task<ApiResponse<ToxicityItemResponse>> AdminUpdateAsync(Guid id, UpsertToxicityItemRequest request, CancellationToken ct = default);
    Task<ApiResponse<ToxicityItemResponse>> AdminToggleActiveAsync(Guid id, CancellationToken ct = default);
    Task<ApiResponse> AdminDeleteAsync(Guid id, CancellationToken ct = default);
}
