using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class AiPackageConfiguration : IEntityTypeConfiguration<AiPackage>
{
    public void Configure(EntityTypeBuilder<AiPackage> builder)
    {
        builder.ToTable("AiPackages");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.Code).IsRequired().HasMaxLength(60);
        builder.HasIndex(x => x.Code).IsUnique();
        builder.Property(x => x.Name).IsRequired().HasMaxLength(150);
        builder.Property(x => x.PackageType).IsRequired().HasMaxLength(30);
        builder.Property(x => x.PriceVnd).HasColumnType("numeric(14,2)").IsRequired();
        builder.Property(x => x.Description).HasMaxLength(500);
        builder.Property(x => x.IsActive).IsRequired().HasDefaultValue(true);
        builder.Property(x => x.CreatedAt).IsRequired();
    }
}
