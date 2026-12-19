using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class AiFeatureUsageConfiguration : IEntityTypeConfiguration<AiFeatureUsage>
{
    public void Configure(EntityTypeBuilder<AiFeatureUsage> builder)
    {
        builder.ToTable("AiFeatureUsages");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.FeatureCode).IsRequired().HasMaxLength(50);
        builder.Property(x => x.PeriodKey).IsRequired().HasMaxLength(10);
        builder.Property(x => x.UsedCount).IsRequired().HasDefaultValue(0);
        builder.Property(x => x.QuotaLimitSnapshot).IsRequired().HasDefaultValue(5);
        builder.Property(x => x.CreatedAt).IsRequired();

        builder.HasIndex(x => new { x.UserId, x.FeatureCode, x.PeriodKey }).IsUnique();

        builder.HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
