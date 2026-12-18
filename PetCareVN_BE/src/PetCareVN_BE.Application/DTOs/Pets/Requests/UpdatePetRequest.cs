using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.Pets.Requests;

public class UpdatePetRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.NameRequired)]
    [StringLength(100, ErrorMessage = ApiMessageHelper.Validation.NameMaxLength)]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.BreedIdRequired)]
    public Guid BreedId { get; set; }

    [StringLength(100, ErrorMessage = ApiMessageHelper.Validation.NameMaxLength)]
    public string? CustomBreedName { get; set; }

    public PetGender Gender { get; set; } = PetGender.Unknown;

    public DateOnly? DateOfBirth { get; set; }

    [Range(0, 360, ErrorMessage = ApiMessageHelper.Validation.EstimatedAgeInvalidRange)]
    public int? EstimatedAgeMonths { get; set; }

    [Range(0.05, 150.0, ErrorMessage = ApiMessageHelper.Validation.WeightInvalidRange)]
    public decimal? WeightKg { get; set; }

    public bool IsNeutered { get; set; } = false;

    [StringLength(500)]
    public string? Allergies { get; set; }

    [StringLength(1000)]
    public string? MedicalConditions { get; set; }
}
