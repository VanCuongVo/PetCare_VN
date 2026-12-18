using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.Pets.Responses;

public class PetDetailResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public Guid SpeciesId { get; set; }
    public string SpeciesCode { get; set; } = string.Empty;
    public string SpeciesName { get; set; } = string.Empty;
    public Guid BreedId { get; set; }
    public string BreedName { get; set; } = string.Empty;
    public string? CustomBreedName { get; set; }
    public PetGender Gender { get; set; }
    public DateOnly? DateOfBirth { get; set; }
    public bool IsBirthDateEstimated { get; set; }
    public decimal? WeightKg { get; set; }
    public bool IsNeutered { get; set; }
    public string? Allergies { get; set; }
    public string? MedicalConditions { get; set; }
    public string? AvatarUrl { get; set; }
    public PetStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
