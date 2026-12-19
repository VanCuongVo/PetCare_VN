using System.Collections.Concurrent;
using Microsoft.EntityFrameworkCore.Storage;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Common;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Infrastructure.Persistence.Context;

namespace PetCareVN_BE.Infrastructure.Persistence.Repositories;

public class UnitOfWork : IUnitOfWork
{
    private readonly AppDbContext _dbContext;
    private readonly ConcurrentDictionary<Type, object> _repositories = new();
    private IPetRepository? _petRepository;
    private IMedicalRecordRepository? _medicalRecordRepository;
    private IPetShareProfileRepository? _petShareProfileRepository;
    private IDbContextTransaction? _currentTransaction;

    public UnitOfWork(AppDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public IGenericRepository<T> Repository<T>() where T : BaseEntity
    {
        return (IGenericRepository<T>)_repositories.GetOrAdd(
            typeof(T),
            _ => new GenericRepository<T>(_dbContext));
    }

    public IGenericRepository<User> Users => Repository<User>();
    public IGenericRepository<RefreshToken> RefreshTokens => Repository<RefreshToken>();
    public IGenericRepository<PasswordResetOtp> PasswordResetOtps => Repository<PasswordResetOtp>();
    public IGenericRepository<PetSpecies> PetSpecies => Repository<PetSpecies>();
    public IGenericRepository<PetBreed> PetBreeds => Repository<PetBreed>();
    public IGenericRepository<MedicalRecordType> MedicalRecordTypes => Repository<MedicalRecordType>();
    public IGenericRepository<OcrConfiguration> OcrConfigurations => Repository<OcrConfiguration>();
    public IGenericRepository<OcrDocumentCategory> OcrDocumentCategories => Repository<OcrDocumentCategory>();
    public IGenericRepository<ToxicityItem> ToxicityItems => Repository<ToxicityItem>();
    public IGenericRepository<SystemMeta> SystemMeta => Repository<SystemMeta>();
    public IGenericRepository<SymptomTriageRecord> SymptomTriageRecords => Repository<SymptomTriageRecord>();
    public IGenericRepository<AiFeatureUsage> AiFeatureUsages => Repository<AiFeatureUsage>();
    public IGenericRepository<SymptomTriageConfig> SymptomTriageConfigs => Repository<SymptomTriageConfig>();
    public IGenericRepository<AiPackage> AiPackages => Repository<AiPackage>();
    public IGenericRepository<UserAiWallet> UserAiWallets => Repository<UserAiWallet>();
    public IGenericRepository<UserAiSubscription> UserAiSubscriptions => Repository<UserAiSubscription>();
    public IGenericRepository<AiPackageOrder> AiPackageOrders => Repository<AiPackageOrder>();
    public IPetRepository Pets => _petRepository ??= new PetRepository(_dbContext);
    public IMedicalRecordRepository MedicalRecords => _medicalRecordRepository ??= new MedicalRecordRepository(_dbContext);
    public IPetShareProfileRepository PetShareProfiles => _petShareProfileRepository ??= new PetShareProfileRepository(_dbContext);

    public Task<int> SaveChangesAsync(CancellationToken ct = default)
    {
        return _dbContext.SaveChangesAsync(ct);
    }

    public async Task BeginTransactionAsync(CancellationToken ct = default)
    {
        if (_currentTransaction is not null)
        {
            return;
        }

        _currentTransaction = await _dbContext.Database.BeginTransactionAsync(ct);
    }

    public async Task CommitTransactionAsync(CancellationToken ct = default)
    {
        if (_currentTransaction is null)
        {
            return;
        }

        try
        {
            await _dbContext.SaveChangesAsync(ct);
            await _currentTransaction.CommitAsync(ct);
        }
        finally
        {
            await _currentTransaction.DisposeAsync();
            _currentTransaction = null;
        }
    }

    public async Task RollbackTransactionAsync(CancellationToken ct = default)
    {
        if (_currentTransaction is null)
        {
            return;
        }

        try
        {
            await _currentTransaction.RollbackAsync(ct);
        }
        finally
        {
            await _currentTransaction.DisposeAsync();
            _currentTransaction = null;
        }
    }

    public async ValueTask DisposeAsync()
    {
        if (_currentTransaction is not null)
        {
            await _currentTransaction.DisposeAsync();
            _currentTransaction = null;
        }
    }
}
