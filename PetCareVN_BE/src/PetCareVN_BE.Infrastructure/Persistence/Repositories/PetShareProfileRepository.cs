using Microsoft.EntityFrameworkCore;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;
using PetCareVN_BE.Infrastructure.Persistence.Context;

namespace PetCareVN_BE.Infrastructure.Persistence.Repositories;

public class PetShareProfileRepository : GenericRepository<PetShareProfile>, IPetShareProfileRepository
{
    private readonly AppDbContext _dbContext;

    public PetShareProfileRepository(AppDbContext dbContext) : base(dbContext)
    {
        _dbContext = dbContext;
    }

    public Task<PetShareProfile?> GetByPetIdAsync(Guid petId, CancellationToken ct = default)
    {
        return _dbContext.PetShareProfiles
            .FirstOrDefaultAsync(s => s.PetId == petId, ct);
    }

    public Task<PetShareProfile?> GetActiveByShareTokenWithPetAsync(string shareToken, CancellationToken ct = default)
    {
        return _dbContext.PetShareProfiles
            .Include(s => s.Pet)
                .ThenInclude(p => p.User)
            .Include(s => s.Pet)
                .ThenInclude(p => p.Breed)
                    .ThenInclude(b => b.Species)
            .FirstOrDefaultAsync(
                s => s.ShareToken == shareToken && s.Status == ShareProfileStatus.Active,
                ct);
    }
}
