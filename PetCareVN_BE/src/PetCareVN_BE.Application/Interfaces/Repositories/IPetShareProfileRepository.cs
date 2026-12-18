using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Repositories;

public interface IPetShareProfileRepository : IGenericRepository<PetShareProfile>
{
    Task<PetShareProfile?> GetByPetIdAsync(Guid petId, CancellationToken ct = default);
    Task<PetShareProfile?> GetActiveByShareTokenWithPetAsync(string shareToken, CancellationToken ct = default);
}
