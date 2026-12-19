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
    IGenericRepository<ToxicityItem> ToxicityItems { get; }
    IGenericRepository<SystemMeta> SystemMeta { get; }
    IGenericRepository<SymptomTriageRecord> SymptomTriageRecords { get; }
    IGenericRepository<AiFeatureUsage> AiFeatureUsages { get; }
    IGenericRepository<SymptomTriageConfig> SymptomTriageConfigs { get; }
    IGenericRepository<AiPackage> AiPackages { get; }
    IGenericRepository<UserAiWallet> UserAiWallets { get; }
    IGenericRepository<UserAiSubscription> UserAiSubscriptions { get; }
    IGenericRepository<AiPackageOrder> AiPackageOrders { get; }
    IPetRepository Pets { get; }
    IMedicalRecordRepository MedicalRecords { get; }
    IPetShareProfileRepository PetShareProfiles { get; }

    Task<int> SaveChangesAsync(CancellationToken ct = default);
    Task BeginTransactionAsync(CancellationToken ct = default);
    Task CommitTransactionAsync(CancellationToken ct = default);
    Task RollbackTransactionAsync(CancellationToken ct = default);
}
