using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class LoginRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.EmailRequired)]
    [EmailAddress(ErrorMessage = ApiMessageHelper.Validation.EmailInvalid)]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.PasswordRequired)]
    public string Password { get; set; } = string.Empty;

    [StringLength(200)]
    public string? DeviceInfo { get; set; }
}
