using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Domain.Entities;

public class MedicalRecordType : BaseEntity
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? IconUrl { get; set; }
    public string? ColorHex { get; set; }
    public int DisplayOrder { get; set; } = 0;
    public CatalogStatus Status { get; set; } = CatalogStatus.Active;

    public ICollection<MedicalRecord> MedicalRecords { get; set; } = new List<MedicalRecord>();
}
