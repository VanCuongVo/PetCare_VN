using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class OcrDocumentCategory : BaseEntity
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsAllowed { get; set; } = true;
    public int DisplayOrder { get; set; } = 0;
    public bool IsActive { get; set; } = true;
}
