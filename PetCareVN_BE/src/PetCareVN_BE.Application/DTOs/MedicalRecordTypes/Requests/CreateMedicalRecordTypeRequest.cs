using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Requests;

public class CreateMedicalRecordTypeRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.CodeRequired)]
    [RegularExpression(@"^[A-Za-z0-9_]{1,30}$", ErrorMessage = ApiMessageHelper.Validation.CodeInvalidFormat)]
    public string Code { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.NameRequired)]
    [StringLength(100, ErrorMessage = ApiMessageHelper.Validation.NameMaxLength)]
    public string Name { get; set; } = string.Empty;

    [StringLength(500, ErrorMessage = ApiMessageHelper.Validation.UrlMaxLength)]
    public string? IconUrl { get; set; }

    [RegularExpression(@"^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$", ErrorMessage = ApiMessageHelper.Validation.ColorHexInvalid)]
    public string? ColorHex { get; set; }

    public int DisplayOrder { get; set; } = 0;
}
