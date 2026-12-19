using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class SymptomTriageRecord : BaseEntity
{
    public Guid UserId { get; set; }
    public Guid PetId { get; set; }
    public string SymptomsText { get; set; } = string.Empty;
    public string? AttachmentUrl { get; set; }
    public string RiskLevel { get; set; } = "YELLOW"; // GREEN | YELLOW | RED
    public string Summary { get; set; } = string.Empty;
    public string PossibleCausesJson { get; set; } = "[]";
    public string HomeCareTipsJson { get; set; } = "[]";
    public string RedFlagsJson { get; set; } = "[]";
    public string MatchedToxicityCodesJson { get; set; } = "[]";
    public string QuotaSource { get; set; } = "FREE_MONTHLY";
    public string ModelUsed { get; set; } = string.Empty;
    public double Confidence { get; set; } = 0.0;
    public int LatencyMs { get; set; } = 0;

    public User User { get; set; } = null!;
    public Pet Pet { get; set; } = null!;
}
