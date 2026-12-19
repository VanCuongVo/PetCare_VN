using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class ToxicityItem : BaseEntity
{
    public string Code { get; set; } = string.Empty;
    public string NameVi { get; set; } = string.Empty;
    public string NameEn { get; set; } = string.Empty;
    public string? Aliases { get; set; }
    public string Category { get; set; } = "FOOD"; // FOOD | PLANT | OTHER
    public string DogRiskLevel { get; set; } = "SAFE"; // SAFE | CAUTION | TOXIC
    public string CatRiskLevel { get; set; } = "SAFE"; // SAFE | CAUTION | TOXIC
    public string Summary { get; set; } = string.Empty;
    public string? ToxicMechanism { get; set; }
    public string? Symptoms { get; set; }
    public string? FirstAidSteps { get; set; }
    public string? ImageUrl { get; set; }
    public int DisplayOrder { get; set; } = 0;
    public bool IsActive { get; set; } = true;
}
