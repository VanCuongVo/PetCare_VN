using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class ChangePasswordRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.CurrentPasswordRequired)]
    public string CurrentPassword { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.NewPasswordRequired)]
    [StringLength(100, MinimumLength = 6, ErrorMessage = ApiMessageHelper.Validation.NewPasswordMinLength)]
    public string NewPassword { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.ConfirmNewPasswordRequired)]
    [Compare(nameof(NewPassword), ErrorMessage = ApiMessageHelper.Validation.ConfirmPasswordMismatch)]
    public string ConfirmNewPassword { get; set; } = string.Empty;
}
