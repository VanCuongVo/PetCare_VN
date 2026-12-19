using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;

public class MedicalRecordResponse
{
    public Guid Id { get; set; }
    public Guid PetId { get; set; }
    public Guid RecordTypeId { get; set; }
    public string RecordTypeCode { get; set; } = string.Empty;
    public string RecordTypeName { get; set; } = string.Empty;
    public string? RecordTypeIconUrl { get; set; }
    public string? RecordTypeColorHex { get; set; }
    public string Title { get; set; } = string.Empty;
    public DateOnly EventDate { get; set; }
    public DateOnly? NextDueDate { get; set; }
    public string? ClinicName { get; set; }
    public string? VeterinarianName { get; set; }
    public string? Notes { get; set; }
    public string? AttachmentUrl { get; set; }
    public bool IsCompleted { get; set; }
    public DateTime? CompletedAt { get; set; }
    public RecordStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
