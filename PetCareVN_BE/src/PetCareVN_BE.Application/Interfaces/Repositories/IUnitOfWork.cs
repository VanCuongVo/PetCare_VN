using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Repositories;

public interface IUnitOfWork : IAsyncDisposable
{
    IGenericRepository<T> Repository<T>() where T : BaseEntity;

    IGenericRepository<User> Users { get; }
    IGenericRepository<RefreshToken> RefreshTokens { get; }
    IGenericRepository<PasswordResetOtp> PasswordResetOtps { get; }
    IGenericRepository<PetSpecies> PetSpecies { get; }
    IGenericRepository<PetBreed> PetBreeds { get; }
    IGenericRepository<MedicalRecordType> MedicalRecordTypes { get; }
    IGenericRepository<OcrConfiguration> OcrConfigurations { get; }
    IGenericRepository<OcrDocumentCategory> OcrDocumentCategories { get; }
    IPetRepository Pets { get; }
    IMedicalRecordRepository MedicalRecords { get; }
    IPetShareProfileRepository PetShareProfiles { get; }

    Task<int> SaveChangesAsync(CancellationToken ct = default);
    Task BeginTransactionAsync(CancellationToken ct = default);
    Task CommitTransactionAsync(CancellationToken ct = default);
    Task RollbackTransactionAsync(CancellationToken ct = default);
}
