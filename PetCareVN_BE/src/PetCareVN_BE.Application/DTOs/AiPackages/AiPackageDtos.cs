namespace PetCareVN_BE.Application.DTOs.AiPackages;

public class AiPackageResponse
{
    public Guid Id { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string PackageType { get; set; } = "CREDIT_PACK"; // CREDIT_PACK | SUBSCRIPTION
    public decimal PriceVnd { get; set; }
    public int CreditsAmount { get; set; }
    public int DurationDays { get; set; }
    public bool IsUnlimited { get; set; }
    public string? Description { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public class UpsertAiPackageRequest
{
    public string Code { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string PackageType { get; set; } = "CREDIT_PACK";
    public decimal PriceVnd { get; set; }
    public int CreditsAmount { get; set; }
    public int DurationDays { get; set; }
    public bool IsUnlimited { get; set; }
    public string? Description { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
}

public class CreateAiOrderRequest
{
    public Guid PackageId { get; set; }
    public string PaymentMethod { get; set; } = "VIETQR";
}

public class AiPackageOrderResponse
{
    public Guid Id { get; set; }
    public string OrderCode { get; set; } = string.Empty;
    public Guid UserId { get; set; }
    public string UserEmail { get; set; } = string.Empty;
    public Guid PackageId { get; set; }
    public string PackageCode { get; set; } = string.Empty;
    public string PackageName { get; set; } = string.Empty;
    public string PackageType { get; set; } = string.Empty;
    public decimal AmountVnd { get; set; }
    public string PaymentMethod { get; set; } = "VIETQR";
    public string Status { get; set; } = "PENDING";
    public string? TransferContent { get; set; }
    public DateTime? PaidAt { get; set; }
    public DateTime ExpiresAt { get; set; }
    public DateTime CreatedAt { get; set; }
}
