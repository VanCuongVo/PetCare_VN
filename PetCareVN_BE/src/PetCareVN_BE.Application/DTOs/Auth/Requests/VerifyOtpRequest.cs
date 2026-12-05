using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class VerifyOtpRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.EmailRequired)]
    [EmailAddress(ErrorMessage = ApiMessageHelper.Validation.EmailInvalid)]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.OtpRequired)]
    [RegularExpression(@"^\d{6}$", ErrorMessage = ApiMessageHelper.Validation.OtpInvalidFormat)]
    public string Otp { get; set; } = string.Empty;
}
