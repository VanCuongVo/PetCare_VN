using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class OcrConfigurationConfiguration : IEntityTypeConfiguration<OcrConfiguration>
{
    public void Configure(EntityTypeBuilder<OcrConfiguration> builder)
    {
        builder.ToTable("OcrConfigurations");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Name)
            .IsRequired()
            .HasMaxLength(100);

        builder.HasIndex(x => x.Name)
            .IsUnique();

        builder.Property(x => x.Provider)
            .IsRequired()
            .HasMaxLength(50)
            .HasDefaultValue("Gemini");

        builder.Property(x => x.Model)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(x => x.ApiKey)
            .HasMaxLength(300);

        builder.Property(x => x.Temperature)
            .IsRequired()
            .HasDefaultValue(0.1);

        builder.Property(x => x.ConfidenceThreshold)
            .IsRequired()
            .HasDefaultValue(0.75);

        builder.Property(x => x.LowConfidenceThreshold)
            .IsRequired()
            .HasDefaultValue(0.50);

        builder.Property(x => x.MaxImageSizeMb)
            .IsRequired()
            .HasDefaultValue(5);

        builder.Property(x => x.MaxItemsPerScan)
            .IsRequired()
            .HasDefaultValue(15);

        builder.Property(x => x.TimeoutSeconds)
            .IsRequired()
            .HasDefaultValue(30);

        builder.Property(x => x.CustomPromptNotes)
            .HasMaxLength(1000);

        builder.Property(x => x.IsActive)
            .IsRequired()
            .HasDefaultValue(false);

        builder.HasIndex(x => x.IsActive);

        builder.Property(x => x.CreatedAt)
            .IsRequired();
    }
}
