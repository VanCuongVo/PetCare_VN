using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.PublicProfile.Responses;

public class PublicPetProfileResponse
{
    public PublicPetInfoResponse Pet { get; set; } = new();
    public PublicEmergencyContactResponse? EmergencyContact { get; set; }
    public List<PublicMedicalItemResponse> Vaccinations { get; set; } = new();
    public List<PublicMedicalItemResponse> Dewormings { get; set; } = new();
    public List<PublicMedicalItemResponse> Checkups { get; set; } = new();
    public DateTime GeneratedAt { get; set; } = DateTime.UtcNow;
}

public class PublicPetInfoResponse
{
    public string Name { get; set; } = string.Empty;
    public string SpeciesCode { get; set; } = string.Empty;
    public string SpeciesName { get; set; } = string.Empty;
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
}

public class PublicEmergencyContactResponse
{
    public string? OwnerName { get; set; }
    public string? OwnerPhone { get; set; }
}

public class PublicMedicalItemResponse
{
    public string RecordTypeCode { get; set; } = string.Empty;
    public string RecordTypeName { get; set; } = string.Empty;
    public string? RecordTypeColorHex { get; set; }
    public string Title { get; set; } = string.Empty;
    public DateOnly EventDate { get; set; }
    public DateOnly? NextDueDate { get; set; }
    public string? ClinicName { get; set; }
    public bool? IsUpToDate { get; set; }
}
