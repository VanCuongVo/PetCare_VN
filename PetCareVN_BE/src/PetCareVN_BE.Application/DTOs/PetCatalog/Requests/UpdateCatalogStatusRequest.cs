using System.ComponentModel.DataAnnotations;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.PetCatalog.Requests;

public class UpdateCatalogStatusRequest
{
    [Required]
    public CatalogStatus Status { get; set; }
}
