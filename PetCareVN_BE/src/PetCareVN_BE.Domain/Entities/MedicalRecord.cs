using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Domain.Entities;

public class MedicalRecord : BaseEntity
{
    public Guid PetId { get; set; }
    public Guid RecordTypeId { get; set; }
    public string Title { get; set; } = string.Empty;
    public DateOnly EventDate { get; set; }
    public DateOnly? NextDueDate { get; set; }
    public string? ClinicName { get; set; }
    public string? VeterinarianName { get; set; }
    public string? Notes { get; set; }
    public string? AttachmentUrl { get; set; }
    public bool IsCompleted { get; set; } = false;
    public DateTime? CompletedAt { get; set; }
    public RecordStatus Status { get; set; } = RecordStatus.Active;
    public DateTime? DeletedAt { get; set; }

    public Pet Pet { get; set; } = null!;
    public MedicalRecordType RecordType { get; set; } = null!;
}
