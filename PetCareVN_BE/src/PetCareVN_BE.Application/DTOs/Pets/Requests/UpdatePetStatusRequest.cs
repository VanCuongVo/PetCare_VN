using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.Pets.Requests;

public class UpdatePetStatusRequest
{
    [Required]
    public PetStatus Status { get; set; }
}
