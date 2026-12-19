using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class AiFeatureUsage : BaseEntity
{
    public Guid UserId { get; set; }
    public string FeatureCode { get; set; } = "SYMPTOM_TRIAGE";
    public string PeriodKey { get; set; } = string.Empty; // YYYY-MM (Asia/Ho_Chi_Minh)
    public int UsedCount { get; set; } = 0;
    public int QuotaLimitSnapshot { get; set; } = 5;

    public User User { get; set; } = null!;
}
