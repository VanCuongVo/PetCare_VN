using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Interfaces.Repositories;

public interface IPetRepository : IGenericRepository<Pet>
{
    Task<List<Pet>> GetByUserIdWithDetailsAsync(Guid userId, PetStatus? status = null, CancellationToken ct = default);
    Task<Pet?> GetByIdWithDetailsAsync(Guid petId, Guid userId, CancellationToken ct = default);
}
