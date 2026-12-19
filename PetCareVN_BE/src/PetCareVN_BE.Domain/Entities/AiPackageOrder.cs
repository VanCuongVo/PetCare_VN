using PetCareVN_BE.Domain.Common;

namespace PetCareVN_BE.Domain.Entities;

public class AiPackageOrder : BaseEntity
{
    public string OrderCode { get; set; } = string.Empty;
    public Guid UserId { get; set; }
    public Guid PackageId { get; set; }
    public decimal AmountVnd { get; set; } = 0;
    public string PaymentMethod { get; set; } = "VIETQR"; // VIETQR | MOMO | VNPAY | IAP
    public string Status { get; set; } = "PENDING"; // PENDING | PAID | CANCELLED | EXPIRED
    public string? ExternalTxnId { get; set; }
    public DateTime? PaidAt { get; set; }
    public DateTime ExpiresAt { get; set; }

    public User User { get; set; } = null!;
    public AiPackage Package { get; set; } = null!;
}
