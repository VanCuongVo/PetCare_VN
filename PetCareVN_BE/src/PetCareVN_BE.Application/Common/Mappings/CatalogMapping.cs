using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;
using PetCareVN_BE.Application.DTOs.PetCatalog.Responses;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Common.Mappings;

public static class CatalogMapping
{
    public static PetSpeciesResponse ToResponse(this PetSpecies species, bool includeActiveBreeds = false) =>
        new()
        {
            Id = species.Id,
            Code = species.Code,
            Name = species.Name,
            IconUrl = species.IconUrl,
            DisplayOrder = species.DisplayOrder,
            Status = species.Status,
            CreatedAt = species.CreatedAt,
            UpdatedAt = species.UpdatedAt,
            Breeds = includeActiveBreeds
                ? species.Breeds
                    .Where(b => b.Status == CatalogStatus.Active)
                    .OrderBy(b => b.DisplayOrder)
                    .ThenBy(b => b.Name)
                    .Select(b => b.ToResponse(species))
                    .ToList()
                : null
        };

    public static PetBreedResponse ToResponse(this PetBreed breed, PetSpecies? species = null)
    {
        var resolvedSpecies = species ?? breed.Species;
        return new()
        {
            Id = breed.Id,
            SpeciesId = breed.SpeciesId,
            SpeciesCode = resolvedSpecies?.Code,
            SpeciesName = resolvedSpecies?.Name,
            Name = breed.Name,
            DisplayOrder = breed.DisplayOrder,
            Status = breed.Status,
            CreatedAt = breed.CreatedAt,
            UpdatedAt = breed.UpdatedAt
        };
    }

    public static MedicalRecordTypeResponse ToResponse(this MedicalRecordType type) =>
        new()
        {
            Id = type.Id,
            Code = type.Code,
            Name = type.Name,
            IconUrl = type.IconUrl,
            ColorHex = type.ColorHex,
            DisplayOrder = type.DisplayOrder,
            Status = type.Status,
            CreatedAt = type.CreatedAt,
            UpdatedAt = type.UpdatedAt
        };
}
