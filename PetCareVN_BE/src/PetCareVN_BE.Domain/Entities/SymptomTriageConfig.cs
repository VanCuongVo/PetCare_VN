using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class SymptomTriageConfig : BaseEntity
{
    public string Name { get; set; } = "Cấu hình AI Sàng lọc mặc định";
    public string Model { get; set; } = "gemini-3.5-flash-lite";
    public string? ApiKey { get; set; }
    public int MonthlyFreeQuota { get; set; } = 5;
    public int MaxImageSizeMb { get; set; } = 5;
    public int TimeoutSeconds { get; set; } = 60;
    public double Temperature { get; set; } = 0.2;
    public string? CustomPromptNotes { get; set; }
    public bool IsActive { get; set; } = true;
}
