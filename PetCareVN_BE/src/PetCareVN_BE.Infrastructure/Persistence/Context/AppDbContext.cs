using Microsoft.EntityFrameworkCore;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Context;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options)
    {
    }

    public DbSet<User> Users => Set<User>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<PasswordResetOtp> PasswordResetOtps => Set<PasswordResetOtp>();
    public DbSet<PetSpecies> PetSpecies => Set<PetSpecies>();
    public DbSet<PetBreed> PetBreeds => Set<PetBreed>();
    public DbSet<MedicalRecordType> MedicalRecordTypes => Set<MedicalRecordType>();
    public DbSet<Pet> Pets => Set<Pet>();
    public DbSet<MedicalRecord> MedicalRecords => Set<MedicalRecord>();
    public DbSet<PetShareProfile> PetShareProfiles => Set<PetShareProfile>();
    public DbSet<OcrConfiguration> OcrConfigurations => Set<OcrConfiguration>();
    public DbSet<OcrDocumentCategory> OcrDocumentCategories => Set<OcrDocumentCategory>();
    public DbSet<ToxicityItem> ToxicityItems => Set<ToxicityItem>();
    public DbSet<SystemMeta> SystemMeta => Set<SystemMeta>();
    public DbSet<SymptomTriageRecord> SymptomTriageRecords => Set<SymptomTriageRecord>();
    public DbSet<AiFeatureUsage> AiFeatureUsages => Set<AiFeatureUsage>();
    public DbSet<SymptomTriageConfig> SymptomTriageConfigs => Set<SymptomTriageConfig>();
    public DbSet<AiPackage> AiPackages => Set<AiPackage>();
    public DbSet<UserAiWallet> UserAiWallets => Set<UserAiWallet>();
    public DbSet<UserAiSubscription> UserAiSubscriptions => Set<UserAiSubscription>();
    public DbSet<AiPackageOrder> AiPackageOrders => Set<AiPackageOrder>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);
        modelBuilder.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
    }
}
