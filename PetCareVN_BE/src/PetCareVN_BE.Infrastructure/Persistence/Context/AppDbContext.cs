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

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);
        modelBuilder.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
    }
}
