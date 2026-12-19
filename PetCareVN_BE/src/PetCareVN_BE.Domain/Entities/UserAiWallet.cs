using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class UserAiWallet : BaseEntity
{
    public Guid UserId { get; set; }
    public int BonusCredits { get; set; } = 0;
    public int TotalPurchasedCredits { get; set; } = 0;

    public User User { get; set; } = null!;
}
