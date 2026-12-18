using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.MedicalRecords.Requests;

public class CreateMedicalRecordRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.RecordTypeIdRequired)]
    public Guid RecordTypeId { get; set; }

    [Required(ErrorMessage = ApiMessageHelper.Validation.TitleRequired)]
    [StringLength(200, ErrorMessage = ApiMessageHelper.Validation.TitleMaxLength)]
    public string Title { get; set; } = string.Empty;

    [Required(ErrorMessage = ApiMessageHelper.Validation.EventDateRequired)]
    public DateOnly EventDate { get; set; }

    public DateOnly? NextDueDate { get; set; }

    [StringLength(200)]
    public string? ClinicName { get; set; }

    [StringLength(100)]
    public string? VeterinarianName { get; set; }

    [StringLength(2000)]
    public string? Notes { get; set; }
}
