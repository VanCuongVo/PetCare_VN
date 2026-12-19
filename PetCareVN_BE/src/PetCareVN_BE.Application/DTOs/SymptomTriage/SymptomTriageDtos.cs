namespace PetCareVN_BE.Application.DTOs.SymptomTriage;

public class MatchedToxicityItemDto
{
    public string Code { get; set; } = string.Empty;
    public string NameVi { get; set; } = string.Empty;
    public string RiskLevelForPet { get; set; } = "CAUTION";
    public string Summary { get; set; } = string.Empty;
    public string? FirstAidSteps { get; set; }
}

public class ActiveSubscriptionDto
{
    public string PackageName { get; set; } = string.Empty;
    public int MonthlyLimit { get; set; }
    public int UsedInPeriod { get; set; }
    public bool IsUnlimited { get; set; }
    public DateTime EndAt { get; set; }
}

public class SymptomTriageQuotaResponse
{
    public string FeatureCode { get; set; } = "SYMPTOM_TRIAGE";
    public string PeriodKey { get; set; } = string.Empty;
    public int UsedCount { get; set; }
    public int MonthlyQuotaLimit { get; set; }
    public int RemainingQuota { get; set; }

    // v2.0 Wallet & Subscription summary
    public int FreeRemaining { get; set; }
    public int BonusCredits { get; set; }
    public int TotalAvailableCredits { get; set; }
    public bool IsUnlimited { get; set; }
    public ActiveSubscriptionDto? ActiveSubscription { get; set; }
    public string ResetDate { get; set; } = string.Empty;
}

public class SymptomTriageResponse
{
    public Guid Id { get; set; }
    public Guid PetId { get; set; }
    public string SymptomsText { get; set; } = string.Empty;
    public string RiskLevel { get; set; } = "YELLOW"; // GREEN | YELLOW | RED
    public string RiskLabel { get; set; } = string.Empty;
    public string Summary { get; set; } = string.Empty;
    public List<string> PossibleCauses { get; set; } = new();
    public List<string> HomeCareTips { get; set; } = new();
    public List<string> RedFlags { get; set; } = new();
    public List<MatchedToxicityItemDto> MatchedToxicityItems { get; set; } = new();
    public string QuotaSource { get; set; } = "FREE_MONTHLY";
    public string Disclaimer { get; set; } = DefaultDisclaimer;
    public string? AttachmentUrl { get; set; }
    public double Confidence { get; set; }
    public int RemainingQuota { get; set; }
    public int MonthlyQuotaLimit { get; set; }
    public int BonusCredits { get; set; }
    public int TotalAvailableCredits { get; set; }
    public bool IsUnlimited { get; set; }
    public string ResetDate { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }

    public const string DefaultDisclaimer =
        "Kết quả phân tích bởi AI chỉ mang tính chất tham khảo sơ bộ, không thay thế chẩn đoán hay chỉ định điều trị của bác sĩ thú y.";
}

public class SymptomTriageConfigResponse
{
    public Guid Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Model { get; set; } = string.Empty;
    public bool HasCustomApiKey { get; set; }
    public int MonthlyFreeQuota { get; set; }
    public int MaxImageSizeMb { get; set; }
    public int TimeoutSeconds { get; set; }
    public double Temperature { get; set; }
    public string? CustomPromptNotes { get; set; }
    public bool IsActive { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public class UpdateSymptomTriageConfigRequest
{
    public string Name { get; set; } = string.Empty;
    public string Model { get; set; } = "gemini-3.5-flash-lite";
    public string? ApiKey { get; set; }
    public bool ClearApiKey { get; set; }
    public int MonthlyFreeQuota { get; set; } = 5;
    public int MaxImageSizeMb { get; set; } = 5;
    public int TimeoutSeconds { get; set; } = 60;
    public double Temperature { get; set; } = 0.2;
    public string? CustomPromptNotes { get; set; }
    public bool IsActive { get; set; } = true;
}
