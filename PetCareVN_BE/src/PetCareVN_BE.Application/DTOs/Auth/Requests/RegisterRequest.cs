using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class RegisterRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.FullNameRequired)]
    [StringLength(100, MinimumLength = 2, ErrorMessage = ApiMessageHelper.Validation.FullNameLength)]
    public string FullName { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.EmailRequired)]
    [EmailAddress(ErrorMessage = ApiMessageHelper.Validation.EmailInvalid)]
    [StringLength(150)]
    public string Email { get; set; } = string.Empty;

    [Phone(ErrorMessage = ApiMessageHelper.Validation.PhoneInvalid)]
    [StringLength(20)]
    public string? PhoneNumber { get; set; }

    [Required(ErrorMessage = ApiMessageHelper.Validation.PasswordRequired)]
    [StringLength(100, MinimumLength = 6, ErrorMessage = ApiMessageHelper.Validation.PasswordMinLength)]
    public string Password { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.ConfirmPasswordRequired)]
    [Compare(nameof(Password), ErrorMessage = ApiMessageHelper.Validation.ConfirmPasswordMismatch)]
    public string ConfirmPassword { get; set; } = string.Empty;

    [StringLength(200)]
    public string? DeviceInfo { get; set; }
}
