using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Domain.Entities;

public class PetShareProfile : BaseEntity
{
    public Guid PetId { get; set; }
    public string ShareToken { get; set; } = string.Empty;
    public ShareProfileStatus Status { get; set; } = ShareProfileStatus.Disabled;
    public bool ShowOwnerName { get; set; } = true;
    public bool ShowOwnerPhone { get; set; } = false;
    public bool ShowCheckupHistory { get; set; } = false;
    public int ViewCount { get; set; } = 0;
    public DateTime? LastViewedAt { get; set; }

    public Pet Pet { get; set; } = null!;
}
