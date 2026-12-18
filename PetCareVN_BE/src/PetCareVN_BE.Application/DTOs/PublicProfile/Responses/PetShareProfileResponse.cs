using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.PublicProfile.Responses;

public class PetShareProfileResponse
{
    public Guid PetId { get; set; }
    public string? ShareToken { get; set; }
    public string? ShareUrl { get; set; }
    public ShareProfileStatus Status { get; set; }
    public bool ShowOwnerName { get; set; }
    public bool ShowOwnerPhone { get; set; }
    public bool ShowCheckupHistory { get; set; }
    public int ViewCount { get; set; }
    public DateTime? LastViewedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
