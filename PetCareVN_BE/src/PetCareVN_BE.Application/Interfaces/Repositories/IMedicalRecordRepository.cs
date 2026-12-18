using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Repositories;

public interface IMedicalRecordRepository : IGenericRepository<MedicalRecord>
{
    Task<(List<MedicalRecord> Items, int TotalCount)> GetTimelinePagedAsync(
        Guid petId,
        IReadOnlyCollection<Guid>? recordTypeIds,
        DateOnly? fromDate,
        DateOnly? toDate,
        string? keyword,
        int page,
        int pageSize,
        CancellationToken ct = default);

    Task<MedicalRecord?> GetByIdWithTypeAsync(Guid recordId, Guid petId, CancellationToken ct = default);

    Task<List<MedicalRecord>> GetActiveByPetIdWithTypesAsync(Guid petId, CancellationToken ct = default);
}
