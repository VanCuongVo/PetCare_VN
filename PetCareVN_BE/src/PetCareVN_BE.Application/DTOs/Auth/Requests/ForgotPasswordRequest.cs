using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class ForgotPasswordRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.EmailRequired)]
    [EmailAddress(ErrorMessage = ApiMessageHelper.Validation.EmailInvalid)]
    public string Email { get; set; } = string.Empty;
}
