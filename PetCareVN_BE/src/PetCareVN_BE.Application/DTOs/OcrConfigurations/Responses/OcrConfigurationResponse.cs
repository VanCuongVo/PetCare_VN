namespace PetCareVN_BE.Application.DTOs.OcrConfigurations.Responses;

public class OcrConfigurationResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Provider { get; set; } = "Gemini";
    public string Model { get; set; } = string.Empty;
    public bool HasApiKey { get; set; }
    public string? ApiKeyMasked { get; set; }
    public double Temperature { get; set; }
    public double ConfidenceThreshold { get; set; }
    public double LowConfidenceThreshold { get; set; }
    public int MaxImageSizeMb { get; set; }
    public int MaxItemsPerScan { get; set; }
    public int TimeoutSeconds { get; set; }
    public string? CustomPromptNotes { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
