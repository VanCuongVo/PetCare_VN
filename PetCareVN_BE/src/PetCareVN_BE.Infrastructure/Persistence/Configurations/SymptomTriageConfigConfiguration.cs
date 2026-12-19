using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class SymptomTriageConfigConfiguration : IEntityTypeConfiguration<SymptomTriageConfig>
{
    public void Configure(EntityTypeBuilder<SymptomTriageConfig> builder)
    {
        builder.ToTable("SymptomTriageConfigs");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.Name).IsRequired().HasMaxLength(120);
        builder.Property(x => x.Model).IsRequired().HasMaxLength(100);
        builder.Property(x => x.ApiKey).HasMaxLength(300);
        builder.Property(x => x.MonthlyFreeQuota).IsRequired().HasDefaultValue(5);
        builder.Property(x => x.MaxImageSizeMb).IsRequired().HasDefaultValue(5);
        builder.Property(x => x.TimeoutSeconds).IsRequired().HasDefaultValue(60);
        builder.Property(x => x.Temperature).IsRequired().HasDefaultValue(0.2);
        builder.Property(x => x.CustomPromptNotes).HasMaxLength(1500);
        builder.Property(x => x.IsActive).IsRequired().HasDefaultValue(true);
        builder.Property(x => x.CreatedAt).IsRequired();
    }
}
