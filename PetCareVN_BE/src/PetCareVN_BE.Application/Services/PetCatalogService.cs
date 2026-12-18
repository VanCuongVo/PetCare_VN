using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Application.DTOs.PetCatalog.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class PetCatalogService : IPetCatalogService
{
    private const string ActiveSpeciesCacheKey = "catalog:pet-species:active";
    private const string ActiveSpeciesWithBreedsCacheKey = "catalog:pet-species:active:with-breeds";
    private static readonly TimeSpan CatalogCacheTtl = TimeSpan.FromMinutes(30);

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICacheService _cacheService;

    public PetCatalogService(IUnitOfWork unitOfWork, ICacheService cacheService)
    {
        _unitOfWork = unitOfWork;
        _cacheService = cacheService;
    }

    private static string BuildSpeciesBreedsCacheKey(Guid speciesId) => $"catalog:pet-breeds:species:{speciesId}";

    public async Task<ApiResponse<List<PetSpeciesResponse>>> GetActiveSpeciesAsync(
        bool includeBreeds = false,
        CancellationToken ct = default)
    {
        var cacheKey = includeBreeds ? ActiveSpeciesWithBreedsCacheKey : ActiveSpeciesCacheKey;
        var cached = await _cacheService.GetAsync<List<PetSpeciesResponse>>(cacheKey, ct);
        if (cached is not null)
        {
            return ApiResponse<List<PetSpeciesResponse>>.Ok(cached, ApiMessageHelper.Catalog.GetSpeciesSuccess);
        }

        List<PetSpecies> speciesList = includeBreeds
            ? await _unitOfWork.PetSpecies.FindAsync(s => s.Status == CatalogStatus.Active, ct, s => s.Breeds)
            : await _unitOfWork.PetSpecies.FindAsync(s => s.Status == CatalogStatus.Active, ct);

        var result = speciesList
            .OrderBy(s => s.DisplayOrder)
            .ThenBy(s => s.Name)
            .Select(s => s.ToResponse(includeBreeds))
            .ToList();

        await _cacheService.SetAsync(cacheKey, result, CatalogCacheTtl, ct);
        return ApiResponse<List<PetSpeciesResponse>>.Ok(result, ApiMessageHelper.Catalog.GetSpeciesSuccess);
    }

    public async Task<ApiResponse<List<PetBreedResponse>>> GetActiveBreedsBySpeciesAsync(
        Guid speciesId,
        string? keyword = null,
        CancellationToken ct = default)
    {
        var cacheKey = BuildSpeciesBreedsCacheKey(speciesId);
        var breeds = await _cacheService.GetAsync<List<PetBreedResponse>>(cacheKey, ct);

        if (breeds is null)
        {
            var species = await _unitOfWork.PetSpecies.FirstOrDefaultAsync(
                s => s.Id == speciesId && s.Status == CatalogStatus.Active,
                ct);

            if (species is null)
            {
                return ApiResponse<List<PetBreedResponse>>.Fail(
                    ApiMessageHelper.Catalog.SpeciesNotFound,
                    404,
                    ApiErrorCodeHelper.SpeciesNotFound);
            }

            var breedEntities = await _unitOfWork.PetBreeds.FindAsync(
                b => b.SpeciesId == speciesId && b.Status == CatalogStatus.Active,
                ct);

            breeds = breedEntities
                .OrderBy(b => b.DisplayOrder)
                .ThenBy(b => b.Name)
                .Select(b => b.ToResponse(species))
                .ToList();

            await _cacheService.SetAsync(cacheKey, breeds, CatalogCacheTtl, ct);
        }

        var normalizedKeyword = StringHelper.NormalizeNullable(keyword);
        var filtered = string.IsNullOrEmpty(normalizedKeyword)
            ? breeds
            : breeds
                .Where(b => b.Name.Contains(normalizedKeyword, StringComparison.OrdinalIgnoreCase))
                .ToList();

        return ApiResponse<List<PetBreedResponse>>.Ok(filtered, ApiMessageHelper.Catalog.GetBreedsSuccess);
    }

    public async Task<ApiResponse<List<PetSpeciesResponse>>> GetAdminSpeciesAsync(
        CatalogStatus? status = null,
        CancellationToken ct = default)
    {
        var speciesList = status.HasValue
            ? await _unitOfWork.PetSpecies.FindAsync(s => s.Status == status.Value, ct)
            : await _unitOfWork.PetSpecies.FindAsync(s => s.Status != CatalogStatus.Deleted, ct);

        var result = speciesList
            .OrderBy(s => s.DisplayOrder)
            .ThenBy(s => s.Name)
            .Select(s => s.ToResponse())
            .ToList();

        return ApiResponse<List<PetSpeciesResponse>>.Ok(result, ApiMessageHelper.Catalog.GetSpeciesSuccess);
    }

    public async Task<ApiResponse<PetSpeciesResponse>> CreateSpeciesAsync(
        CreatePetSpeciesRequest request,
        CancellationToken ct = default)
    {
        var normalizedCode = StringHelper.NormalizeCode(request.Code);
        var normalizedName = request.Name.Trim();

        if (await _unitOfWork.PetSpecies.AnyAsync(s => s.Code == normalizedCode, ct))
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesCodeAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        if (await _unitOfWork.PetSpecies.AnyAsync(s => s.Name.ToLower() == normalizedName.ToLower(), ct))
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var species = new PetSpecies
        {
            Code = normalizedCode,
            Name = normalizedName,
            IconUrl = StringHelper.NormalizeNullable(request.IconUrl),
            DisplayOrder = request.DisplayOrder,
            Status = CatalogStatus.Active,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.PetSpecies.AddAsync(species, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(species.Id, ct);

        return ApiResponse<PetSpeciesResponse>.Created(species.ToResponse(), ApiMessageHelper.Catalog.CreateSpeciesSuccess);
    }

    public async Task<ApiResponse<PetSpeciesResponse>> UpdateSpeciesAsync(
        Guid speciesId,
        UpdatePetSpeciesRequest request,
        CancellationToken ct = default)
    {
        var species = await _unitOfWork.PetSpecies.GetByIdAsync(speciesId, ct);
        if (species is null)
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNotFound,
                404,
                ApiErrorCodeHelper.SpeciesNotFound);
        }

        var normalizedCode = StringHelper.NormalizeCode(request.Code);
        var normalizedName = request.Name.Trim();

        if (await _unitOfWork.PetSpecies.AnyAsync(s => s.Id != speciesId && s.Code == normalizedCode, ct))
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesCodeAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        if (await _unitOfWork.PetSpecies.AnyAsync(s => s.Id != speciesId && s.Name.ToLower() == normalizedName.ToLower(), ct))
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        species.Code = normalizedCode;
        species.Name = normalizedName;
        species.IconUrl = StringHelper.NormalizeNullable(request.IconUrl);
        species.DisplayOrder = request.DisplayOrder;
        species.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.PetSpecies.Update(species);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(species.Id, ct);

        return ApiResponse<PetSpeciesResponse>.Ok(species.ToResponse(), ApiMessageHelper.Catalog.UpdateSpeciesSuccess);
    }

    public async Task<ApiResponse<PetSpeciesResponse>> UpdateSpeciesStatusAsync(
        Guid speciesId,
        UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var species = await _unitOfWork.PetSpecies.GetByIdAsync(speciesId, ct);
        if (species is null)
        {
            return ApiResponse<PetSpeciesResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNotFound,
                404,
                ApiErrorCodeHelper.SpeciesNotFound);
        }

        species.Status = request.Status;
        species.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.PetSpecies.Update(species);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(species.Id, ct);

        return ApiResponse<PetSpeciesResponse>.Ok(species.ToResponse(), ApiMessageHelper.Catalog.UpdateSpeciesStatusSuccess);
    }

    public async Task<ApiResponse> DeleteSpeciesAsync(Guid speciesId, CancellationToken ct = default)
    {
        var species = await _unitOfWork.PetSpecies.GetByIdAsync(speciesId, ct);
        if (species is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.SpeciesNotFound,
                404,
                ApiErrorCodeHelper.SpeciesNotFound);
        }

        if (await _unitOfWork.PetBreeds.AnyAsync(b => b.SpeciesId == speciesId, ct))
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.SpeciesInUse,
                409,
                ApiErrorCodeHelper.CatalogInUse);
        }

        _unitOfWork.PetSpecies.Delete(species);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(speciesId, ct);

        return ApiResponse.Ok(ApiMessageHelper.Catalog.DeleteSpeciesSuccess);
    }

    public async Task<ApiResponse<List<PetBreedResponse>>> GetAdminBreedsAsync(
        Guid? speciesId = null,
        string? keyword = null,
        CatalogStatus? status = null,
        CancellationToken ct = default)
    {
        var breeds = await _unitOfWork.PetBreeds.FindAsync(
            b => (!speciesId.HasValue || b.SpeciesId == speciesId.Value)
                 && (status.HasValue ? b.Status == status.Value : b.Status != CatalogStatus.Deleted),
            ct,
            b => b.Species);

        var normalizedKeyword = StringHelper.NormalizeNullable(keyword);
        var query = breeds.AsEnumerable();

        if (!string.IsNullOrEmpty(normalizedKeyword))
        {
            query = query.Where(b =>
                b.Name.Contains(normalizedKeyword, StringComparison.OrdinalIgnoreCase)
                || b.Species.Name.Contains(normalizedKeyword, StringComparison.OrdinalIgnoreCase));
        }

        var result = query
            .OrderBy(b => b.Species.DisplayOrder)
            .ThenBy(b => b.DisplayOrder)
            .ThenBy(b => b.Name)
            .Select(b => b.ToResponse())
            .ToList();

        return ApiResponse<List<PetBreedResponse>>.Ok(result, ApiMessageHelper.Catalog.GetBreedsSuccess);
    }

    public async Task<ApiResponse<PetBreedResponse>> CreateBreedAsync(
        CreatePetBreedRequest request,
        CancellationToken ct = default)
    {
        var species = await _unitOfWork.PetSpecies.GetByIdAsync(request.SpeciesId, ct);
        if (species is null)
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNotFound,
                404,
                ApiErrorCodeHelper.SpeciesNotFound);
        }

        var normalizedName = request.Name.Trim();
        if (await _unitOfWork.PetBreeds.AnyAsync(
                b => b.SpeciesId == request.SpeciesId && b.Name.ToLower() == normalizedName.ToLower(),
                ct))
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.BreedNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var breed = new PetBreed
        {
            SpeciesId = request.SpeciesId,
            Name = normalizedName,
            DisplayOrder = request.DisplayOrder,
            Status = CatalogStatus.Active,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.PetBreeds.AddAsync(breed, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(breed.SpeciesId, ct);

        return ApiResponse<PetBreedResponse>.Created(breed.ToResponse(species), ApiMessageHelper.Catalog.CreateBreedSuccess);
    }

    public async Task<ApiResponse<PetBreedResponse>> UpdateBreedAsync(
        Guid breedId,
        UpdatePetBreedRequest request,
        CancellationToken ct = default)
    {
        var breed = await _unitOfWork.PetBreeds.GetByIdAsync(breedId, ct);
        if (breed is null)
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.BreedNotFound,
                404,
                ApiErrorCodeHelper.BreedNotFound);
        }

        var species = await _unitOfWork.PetSpecies.GetByIdAsync(request.SpeciesId, ct);
        if (species is null)
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.SpeciesNotFound,
                404,
                ApiErrorCodeHelper.SpeciesNotFound);
        }

        var normalizedName = request.Name.Trim();
        if (await _unitOfWork.PetBreeds.AnyAsync(
                b => b.Id != breedId && b.SpeciesId == request.SpeciesId && b.Name.ToLower() == normalizedName.ToLower(),
                ct))
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.BreedNameAlreadyExists,
                409,
                ApiErrorCodeHelper.Conflict);
        }

        var oldSpeciesId = breed.SpeciesId;

        breed.SpeciesId = request.SpeciesId;
        breed.Name = normalizedName;
        breed.DisplayOrder = request.DisplayOrder;
        breed.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.PetBreeds.Update(breed);
        await _unitOfWork.SaveChangesAsync(ct);

        await InvalidateSpeciesCachesAsync(oldSpeciesId, ct);
        if (oldSpeciesId != breed.SpeciesId)
        {
            await InvalidateSpeciesCachesAsync(breed.SpeciesId, ct);
        }

        return ApiResponse<PetBreedResponse>.Ok(breed.ToResponse(species), ApiMessageHelper.Catalog.UpdateBreedSuccess);
    }

    public async Task<ApiResponse<PetBreedResponse>> UpdateBreedStatusAsync(
        Guid breedId,
        UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var breed = await _unitOfWork.PetBreeds.FirstOrDefaultAsync(b => b.Id == breedId, ct, b => b.Species);
        if (breed is null)
        {
            return ApiResponse<PetBreedResponse>.Fail(
                ApiMessageHelper.Catalog.BreedNotFound,
                404,
                ApiErrorCodeHelper.BreedNotFound);
        }

        breed.Status = request.Status;
        breed.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.PetBreeds.Update(breed);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(breed.SpeciesId, ct);

        return ApiResponse<PetBreedResponse>.Ok(breed.ToResponse(), ApiMessageHelper.Catalog.UpdateBreedStatusSuccess);
    }

    public async Task<ApiResponse> DeleteBreedAsync(Guid breedId, CancellationToken ct = default)
    {
        var breed = await _unitOfWork.PetBreeds.GetByIdAsync(breedId, ct);
        if (breed is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.BreedNotFound,
                404,
                ApiErrorCodeHelper.BreedNotFound);
        }

        if (await _unitOfWork.Pets.AnyAsync(p => p.BreedId == breedId, ct))
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Catalog.BreedInUse,
                409,
                ApiErrorCodeHelper.CatalogInUse);
        }

        var speciesId = breed.SpeciesId;
        _unitOfWork.PetBreeds.Delete(breed);
        await _unitOfWork.SaveChangesAsync(ct);
        await InvalidateSpeciesCachesAsync(speciesId, ct);

        return ApiResponse.Ok(ApiMessageHelper.Catalog.DeleteBreedSuccess);
    }

    private async Task InvalidateSpeciesCachesAsync(Guid speciesId, CancellationToken ct)
    {
        await _cacheService.RemoveAsync(ActiveSpeciesCacheKey, ct);
        await _cacheService.RemoveAsync(ActiveSpeciesWithBreedsCacheKey, ct);
        await _cacheService.RemoveAsync(BuildSpeciesBreedsCacheKey(speciesId), ct);
    }
}
