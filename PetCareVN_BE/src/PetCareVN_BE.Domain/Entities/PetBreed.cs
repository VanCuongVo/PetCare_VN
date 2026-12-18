using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Domain.Entities;

public class PetBreed : BaseEntity
{
    public Guid SpeciesId { get; set; }
    public string Name { get; set; } = string.Empty;
    public int DisplayOrder { get; set; } = 0;
    public CatalogStatus Status { get; set; } = CatalogStatus.Active;

    public PetSpecies Species { get; set; } = null!;
    public ICollection<Pet> Pets { get; set; } = new List<Pet>();
}
