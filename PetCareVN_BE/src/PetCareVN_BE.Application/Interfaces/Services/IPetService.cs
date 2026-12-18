using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Pets.Requests;
using PetCareVN_BE.Application.DTOs.Pets.Responses;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IPetService
{
    Task<ApiResponse<List<PetSummaryResponse>>> GetMyPetsAsync(Guid userId, PetStatus? status = null, CancellationToken ct = default);
    Task<ApiResponse<PetDetailResponse>> GetMyPetByIdAsync(Guid userId, Guid petId, CancellationToken ct = default);
    Task<ApiResponse<PetDetailResponse>> CreatePetAsync(Guid userId, CreatePetRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetDetailResponse>> UpdatePetAsync(Guid userId, Guid petId, UpdatePetRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetDetailResponse>> UpdatePetStatusAsync(Guid userId, Guid petId, UpdatePetStatusRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetAvatarResponse>> UploadPetAvatarAsync(
        Guid userId,
        Guid petId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default);
    Task<ApiResponse> DeletePetAsync(Guid userId, Guid petId, CancellationToken ct = default);
}
