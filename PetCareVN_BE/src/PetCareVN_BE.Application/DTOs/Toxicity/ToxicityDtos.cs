namespace PetCareVN_BE.Application.DTOs.Toxicity;

public class ToxicityItemResponse
{
    public Guid Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string NameVi { get; set; } = string.Empty;
    public string NameEn { get; set; } = string.Empty;
    public string? Aliases { get; set; }
    public string Category { get; set; } = "FOOD";
    public string DogRiskLevel { get; set; } = "SAFE";
    public string CatRiskLevel { get; set; } = "SAFE";
    public string Summary { get; set; } = string.Empty;
    public string? ToxicMechanism { get; set; }
    public string? Symptoms { get; set; }
    public string? FirstAidSteps { get; set; }
    public string? ImageUrl { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public class ToxicitySyncResponse
{
    public int ServerVersion { get; set; }
    public bool HasUpdate { get; set; }
    public List<ToxicityItemResponse> Items { get; set; } = new();
}

public class UpsertToxicityItemRequest
{
    public string Code { get; set; } = string.Empty;
    public string NameVi { get; set; } = string.Empty;
    public string NameEn { get; set; } = string.Empty;
    public string? Aliases { get; set; }
    public string Category { get; set; } = "FOOD";
    public string DogRiskLevel { get; set; } = "SAFE";
    public string CatRiskLevel { get; set; } = "SAFE";
    public string Summary { get; set; } = string.Empty;
    public string? ToxicMechanism { get; set; }
    public string? Symptoms { get; set; }
    public string? FirstAidSteps { get; set; }
    public string? ImageUrl { get; set; }
    public int DisplayOrder { get; set; } = 0;
    public bool IsActive { get; set; } = true;
}
