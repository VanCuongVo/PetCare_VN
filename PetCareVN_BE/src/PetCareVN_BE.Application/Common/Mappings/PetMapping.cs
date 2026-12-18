using PetCareVN_BE.Application.DTOs.Pets.Responses;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Common.Mappings;

public static class PetMapping
{
    public static PetSummaryResponse ToSummaryResponse(this Pet pet) =>
        new()
        {
            Id = pet.Id,
            Name = pet.Name,
            SpeciesId = pet.Breed.SpeciesId,
            SpeciesCode = pet.Breed.Species.Code,
            SpeciesName = pet.Breed.Species.Name,
            BreedId = pet.BreedId,
            BreedName = pet.Breed.Name,
            CustomBreedName = pet.CustomBreedName,
            Gender = pet.Gender,
            DateOfBirth = pet.DateOfBirth,
            IsBirthDateEstimated = pet.IsBirthDateEstimated,
            WeightKg = pet.WeightKg,
            IsNeutered = pet.IsNeutered,
            AvatarUrl = pet.AvatarUrl,
            Status = pet.Status,
            CreatedAt = pet.CreatedAt
        };

    public static PetDetailResponse ToDetailResponse(this Pet pet) =>
        new()
        {
            Id = pet.Id,
            Name = pet.Name,
            SpeciesId = pet.Breed.SpeciesId,
            SpeciesCode = pet.Breed.Species.Code,
            SpeciesName = pet.Breed.Species.Name,
            BreedId = pet.BreedId,
            BreedName = pet.Breed.Name,
            CustomBreedName = pet.CustomBreedName,
            Gender = pet.Gender,
            DateOfBirth = pet.DateOfBirth,
            IsBirthDateEstimated = pet.IsBirthDateEstimated,
            WeightKg = pet.WeightKg,
            IsNeutered = pet.IsNeutered,
            Allergies = pet.Allergies,
            MedicalConditions = pet.MedicalConditions,
            AvatarUrl = pet.AvatarUrl,
            Status = pet.Status,
            CreatedAt = pet.CreatedAt,
            UpdatedAt = pet.UpdatedAt
        };
}
