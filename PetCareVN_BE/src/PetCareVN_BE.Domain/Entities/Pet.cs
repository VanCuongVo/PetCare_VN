using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Domain.Entities;

public class Pet : BaseEntity
{
    public Guid UserId { get; set; }
    public Guid BreedId { get; set; }
    public string? CustomBreedName { get; set; }
    public string Name { get; set; } = string.Empty;
    public PetGender Gender { get; set; } = PetGender.Unknown;
    public DateOnly? DateOfBirth { get; set; }
    public bool IsBirthDateEstimated { get; set; } = false;
    public decimal? WeightKg { get; set; }
    public bool IsNeutered { get; set; } = false;
    public string? Allergies { get; set; }
    public string? MedicalConditions { get; set; }
    public string? AvatarUrl { get; set; }
    public PetStatus Status { get; set; } = PetStatus.Active;
    public DateTime? DeletedAt { get; set; }

    public User User { get; set; } = null!;
    public PetBreed Breed { get; set; } = null!;
    public ICollection<MedicalRecord> MedicalRecords { get; set; } = new List<MedicalRecord>();
    public PetShareProfile? ShareProfile { get; set; }
}
