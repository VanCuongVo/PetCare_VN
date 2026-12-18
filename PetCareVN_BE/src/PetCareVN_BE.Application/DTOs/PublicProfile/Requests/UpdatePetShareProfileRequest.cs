using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.PublicProfile.Requests;

public class UpdatePetShareProfileRequest
{
    [Required]
    public ShareProfileStatus Status { get; set; }

    public bool ShowOwnerName { get; set; } = true;
    public bool ShowOwnerPhone { get; set; } = false;
    public bool ShowCheckupHistory { get; set; } = false;
}
