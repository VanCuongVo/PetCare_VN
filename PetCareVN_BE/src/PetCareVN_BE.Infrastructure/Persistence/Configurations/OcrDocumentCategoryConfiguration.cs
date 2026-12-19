using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class OcrDocumentCategoryConfiguration : IEntityTypeConfiguration<OcrDocumentCategory>
{
    public void Configure(EntityTypeBuilder<OcrDocumentCategory> builder)
    {
        builder.ToTable("OcrDocumentCategories");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Code)
            .IsRequired()
            .HasMaxLength(60);

        builder.HasIndex(x => x.Code)
            .IsUnique();

        builder.Property(x => x.Name)
            .IsRequired()
            .HasMaxLength(150);

        builder.Property(x => x.Description)
            .HasMaxLength(500);

        builder.Property(x => x.IsAllowed)
            .IsRequired()
            .HasDefaultValue(true);

        builder.Property(x => x.DisplayOrder)
            .IsRequired()
            .HasDefaultValue(0);

        builder.Property(x => x.IsActive)
            .IsRequired()
            .HasDefaultValue(true);

        builder.HasIndex(x => new { x.IsActive, x.DisplayOrder });

        builder.Property(x => x.CreatedAt)
            .IsRequired();
    }
}
