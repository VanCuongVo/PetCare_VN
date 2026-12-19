using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class AiPackage : BaseEntity
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string PackageType { get; set; } = "CREDIT_PACK"; // FREE | CREDIT_PACK | SUBSCRIPTION
    public decimal PriceVnd { get; set; } = 0;
    public int CreditsAmount { get; set; } = 0;
    public int DurationDays { get; set; } = 0;
    public bool IsUnlimited { get; set; } = false;
    public string? Description { get; set; }
    public int DisplayOrder { get; set; } = 0;
    public bool IsActive { get; set; } = true;
}
