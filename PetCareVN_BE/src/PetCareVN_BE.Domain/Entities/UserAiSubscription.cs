using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class UserAiSubscription : BaseEntity
{
    public Guid UserId { get; set; }
    public Guid PackageId { get; set; }
    public DateTime StartAt { get; set; }
    public DateTime EndAt { get; set; }
    public int MonthlyLimit { get; set; } = 50;
    public int UsedInPeriod { get; set; } = 0;
    public bool IsUnlimited { get; set; } = false;
    public string Status { get; set; } = "ACTIVE"; // ACTIVE | EXPIRED | CANCELLED

    public User User { get; set; } = null!;
    public AiPackage Package { get; set; } = null!;
}
