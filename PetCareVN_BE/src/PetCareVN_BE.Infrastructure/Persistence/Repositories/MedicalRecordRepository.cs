using Microsoft.EntityFrameworkCore;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;
using PetCareVN_BE.Infrastructure.Persistence.Context;

namespace PetCareVN_BE.Infrastructure.Persistence.Repositories;

public class MedicalRecordRepository : GenericRepository<MedicalRecord>, IMedicalRecordRepository
{
    private readonly AppDbContext _dbContext;

    public MedicalRecordRepository(AppDbContext dbContext) : base(dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<(List<MedicalRecord> Items, int TotalCount)> GetTimelinePagedAsync(
        Guid petId,
        IReadOnlyCollection<Guid>? recordTypeIds,
        DateOnly? fromDate,
        DateOnly? toDate,
        string? keyword,
        int page,
        int pageSize,
        CancellationToken ct = default)
    {
        var query = _dbContext.MedicalRecords
            .Include(r => r.RecordType)
            .Where(r => r.PetId == petId && r.Status == RecordStatus.Active);

        if (recordTypeIds is { Count: > 0 })
        {
            query = query.Where(r => recordTypeIds.Contains(r.RecordTypeId));
        }

        if (fromDate.HasValue)
        {
            query = query.Where(r => r.EventDate >= fromDate.Value);
        }

        if (toDate.HasValue)
        {
            query = query.Where(r => r.EventDate <= toDate.Value);
        }

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var pattern = $"%{keyword.Trim()}%";
            query = query.Where(r =>
                EF.Functions.ILike(r.Title, pattern)
                || (r.ClinicName != null && EF.Functions.ILike(r.ClinicName, pattern))
                || (r.VeterinarianName != null && EF.Functions.ILike(r.VeterinarianName, pattern))
                || (r.Notes != null && EF.Functions.ILike(r.Notes, pattern)));
        }

        var totalCount = await query.CountAsync(ct);

        var items = await query
            .OrderByDescending(r => r.EventDate)
            .ThenByDescending(r => r.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(ct);

        return (items, totalCount);
    }

    public Task<MedicalRecord?> GetByIdWithTypeAsync(
        Guid recordId,
        Guid petId,
        CancellationToken ct = default)
    {
        return _dbContext.MedicalRecords
            .Include(r => r.RecordType)
            .FirstOrDefaultAsync(
                r => r.Id == recordId && r.PetId == petId && r.Status == RecordStatus.Active,
                ct);
    }

    public Task<List<MedicalRecord>> GetActiveByPetIdWithTypesAsync(
        Guid petId,
        CancellationToken ct = default)
    {
        return _dbContext.MedicalRecords
            .Include(r => r.RecordType)
            .Where(r => r.PetId == petId && r.Status == RecordStatus.Active)
            .OrderByDescending(r => r.EventDate)
            .ThenByDescending(r => r.CreatedAt)
            .ToListAsync(ct);
    }
}
