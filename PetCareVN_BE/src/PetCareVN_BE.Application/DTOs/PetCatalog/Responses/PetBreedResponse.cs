using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.DTOs.PetCatalog.Responses;

public class PetBreedResponse
{
    public Guid Id { get; set; }
    public Guid SpeciesId { get; set; }
    public string? SpeciesCode { get; set; }
    public string? SpeciesName { get; set; }
    public string Name { get; set; } = string.Empty;
    public int DisplayOrder { get; set; }
    public CatalogStatus Status { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}
