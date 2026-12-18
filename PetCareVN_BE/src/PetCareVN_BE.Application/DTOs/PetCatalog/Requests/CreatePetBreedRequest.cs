using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.DTOs.PetCatalog.Requests;

public class CreatePetBreedRequest
{
    [Required(ErrorMessage = ApiMessageHelper.Validation.SpeciesIdRequired)]
    public Guid SpeciesId { get; set; }

    [Required(ErrorMessage = ApiMessageHelper.Validation.NameRequired)]
    [StringLength(100, ErrorMessage = ApiMessageHelper.Validation.NameMaxLength)]
    public string Name { get; set; } = string.Empty;

    public int DisplayOrder { get; set; } = 0;
}
