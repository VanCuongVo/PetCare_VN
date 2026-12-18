using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PublicProfile.Requests;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IPetShareService
{
    Task<ApiResponse<PetShareProfileResponse>> GetShareProfileAsync(
        Guid userId,
        Guid petId,
        string baseUrl,
        CancellationToken ct = default);

    Task<ApiResponse<PetShareProfileResponse>> UpsertShareProfileAsync(
        Guid userId,
        Guid petId,
        UpdatePetShareProfileRequest request,
        string baseUrl,
        CancellationToken ct = default);

    Task<ApiResponse<PetShareProfileResponse>> RegenerateShareTokenAsync(
        Guid userId,
        Guid petId,
        string baseUrl,
        CancellationToken ct = default);

    Task<ApiResponse<PublicPetProfileResponse>> GetPublicProfileAsync(
        string shareToken,
        string? clientIp,
        CancellationToken ct = default);

    Task InvalidatePublicCacheByPetIdAsync(Guid petId, CancellationToken ct = default);
}
