using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class OcrConfiguration : BaseEntity
{
    public string Name { get; set; } = string.Empty;
    public string Provider { get; set; } = "Gemini";
    public string Model { get; set; } = "gemini-2.5-flash";
    public string? ApiKey { get; set; }
    public double Temperature { get; set; } = 0.1;
    public double ConfidenceThreshold { get; set; } = 0.75;
    public double LowConfidenceThreshold { get; set; } = 0.50;
    public int MaxImageSizeMb { get; set; } = 5;
    public int MaxItemsPerScan { get; set; } = 15;
    public int TimeoutSeconds { get; set; } = 30;
    public string? CustomPromptNotes { get; set; }
    public bool IsActive { get; set; } = false;
}
