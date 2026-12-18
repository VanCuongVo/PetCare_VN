using Microsoft.EntityFrameworkCore;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;
using PetCareVN_BE.Infrastructure.Persistence.Context;

namespace PetCareVN_BE.Infrastructure.Persistence.Repositories;

public class PetRepository : GenericRepository<Pet>, IPetRepository
{
    private readonly AppDbContext _dbContext;

    public PetRepository(AppDbContext dbContext) : base(dbContext)
    {
        _dbContext = dbContext;
    }

    public Task<List<Pet>> GetByUserIdWithDetailsAsync(
        Guid userId,
        PetStatus? status = null,
        CancellationToken ct = default)
    {
        var query = _dbContext.Pets
            .Include(p => p.Breed)
                .ThenInclude(b => b.Species)
            .Where(p => p.UserId == userId && p.Status != PetStatus.Deleted);

        if (status.HasValue)
        {
            query = query.Where(p => p.Status == status.Value);
        }

        return query
            .OrderByDescending(p => p.CreatedAt)
            .ToListAsync(ct);
    }

    public Task<Pet?> GetByIdWithDetailsAsync(
        Guid petId,
        Guid userId,
        CancellationToken ct = default)
    {
        return _dbContext.Pets
            .Include(p => p.Breed)
                .ThenInclude(b => b.Species)
            .FirstOrDefaultAsync(
                p => p.Id == petId && p.UserId == userId && p.Status != PetStatus.Deleted,
                ct);
    }
}
