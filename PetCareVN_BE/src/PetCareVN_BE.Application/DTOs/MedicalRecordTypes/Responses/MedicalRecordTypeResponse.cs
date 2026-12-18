using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;

public class MedicalRecordTypeResponse
{
    public Guid Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? IconUrl { get; set; }
    public string? ColorHex { get; set; }
    public int DisplayOrder { get; set; }
    public CatalogStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
