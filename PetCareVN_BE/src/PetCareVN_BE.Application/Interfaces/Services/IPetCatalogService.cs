using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Application.DTOs.PetCatalog.Responses;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IPetCatalogService
{
    // User / App endpoints (Active only, cached)
    Task<ApiResponse<List<PetSpeciesResponse>>> GetActiveSpeciesAsync(bool includeBreeds = false, CancellationToken ct = default);
    Task<ApiResponse<List<PetBreedResponse>>> GetActiveBreedsBySpeciesAsync(Guid speciesId, string? keyword = null, CancellationToken ct = default);

    // Admin endpoints — Species
    Task<ApiResponse<List<PetSpeciesResponse>>> GetAdminSpeciesAsync(CatalogStatus? status = null, CancellationToken ct = default);
    Task<ApiResponse<PetSpeciesResponse>> CreateSpeciesAsync(CreatePetSpeciesRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetSpeciesResponse>> UpdateSpeciesAsync(Guid speciesId, UpdatePetSpeciesRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetSpeciesResponse>> UpdateSpeciesStatusAsync(Guid speciesId, UpdateCatalogStatusRequest request, CancellationToken ct = default);
    Task<ApiResponse> DeleteSpeciesAsync(Guid speciesId, CancellationToken ct = default);

    // Admin endpoints — Breeds
    Task<ApiResponse<List<PetBreedResponse>>> GetAdminBreedsAsync(
        Guid? speciesId = null,
        string? keyword = null,
        CatalogStatus? status = null,
        CancellationToken ct = default);
    Task<ApiResponse<PetBreedResponse>> CreateBreedAsync(CreatePetBreedRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetBreedResponse>> UpdateBreedAsync(Guid breedId, UpdatePetBreedRequest request, CancellationToken ct = default);
    Task<ApiResponse<PetBreedResponse>> UpdateBreedStatusAsync(Guid breedId, UpdateCatalogStatusRequest request, CancellationToken ct = default);
    Task<ApiResponse> DeleteBreedAsync(Guid breedId, CancellationToken ct = default);
}
