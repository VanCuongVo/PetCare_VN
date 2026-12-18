using System.Linq.Expressions;
using Microsoft.EntityFrameworkCore;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Infrastructure.Persistence.Context;

namespace PetCareVN_BE.Infrastructure.Persistence.Repositories;

public class GenericRepository<T> : IGenericRepository<T> where T : BaseEntity
{
    private readonly DbSet<T> _dbSet;

    public GenericRepository(AppDbContext dbContext)
    {
        _dbSet = dbContext.Set<T>();
    }

    public Task<List<T>> GetAllAsync(CancellationToken ct = default)
        => _dbSet.ToListAsync(ct);

    public Task<T?> GetByIdAsync(Guid id, CancellationToken ct = default)
        => _dbSet.FirstOrDefaultAsync(x => x.Id == id, ct);

    public Task<T?> FirstOrDefaultAsync(
        Expression<Func<T, bool>> predicate,
        CancellationToken ct = default,
        params Expression<Func<T, object>>[] includes)
    {
        var query = includes.Aggregate(_dbSet.AsQueryable(), (current, include) => current.Include(include));
        return query.FirstOrDefaultAsync(predicate, ct);
    }

    public Task<List<T>> FindAsync(
        Expression<Func<T, bool>> predicate,
        CancellationToken ct = default,
        params Expression<Func<T, object>>[] includes)
    {
        var query = includes.Aggregate(_dbSet.AsQueryable(), (current, include) => current.Include(include));
        return query.Where(predicate).ToListAsync(ct);
    }

    public Task<bool> AnyAsync(Expression<Func<T, bool>> predicate, CancellationToken ct = default)
        => _dbSet.AnyAsync(predicate, ct);

    public async Task AddAsync(T entity, CancellationToken ct = default)
        => await _dbSet.AddAsync(entity, ct);

    public void Update(T entity)
        => _dbSet.Update(entity);

    public void Delete(T entity)
        => _dbSet.Remove(entity);
}
