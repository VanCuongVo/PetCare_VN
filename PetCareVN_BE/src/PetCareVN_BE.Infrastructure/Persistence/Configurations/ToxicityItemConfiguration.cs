using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class ToxicityItemConfiguration : IEntityTypeConfiguration<ToxicityItem>
{
    public void Configure(EntityTypeBuilder<ToxicityItem> builder)
    {
        builder.ToTable("ToxicityItems");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.Code).IsRequired().HasMaxLength(60);
        builder.HasIndex(x => x.Code).IsUnique();

        builder.Property(x => x.NameVi).IsRequired().HasMaxLength(150);
        builder.Property(x => x.NameEn).IsRequired().HasMaxLength(150);
        builder.Property(x => x.Aliases).HasMaxLength(500);
        builder.Property(x => x.Category).IsRequired().HasMaxLength(30).HasDefaultValue("FOOD");
        builder.Property(x => x.DogRiskLevel).IsRequired().HasMaxLength(20).HasDefaultValue("SAFE");
        builder.Property(x => x.CatRiskLevel).IsRequired().HasMaxLength(20).HasDefaultValue("SAFE");
        builder.Property(x => x.Summary).IsRequired().HasMaxLength(400);
        builder.Property(x => x.ImageUrl).HasMaxLength(500);
        builder.Property(x => x.DisplayOrder).IsRequired().HasDefaultValue(0);
        builder.Property(x => x.IsActive).IsRequired().HasDefaultValue(true);
        builder.Property(x => x.CreatedAt).IsRequired();

        builder.HasIndex(x => new { x.IsActive, x.Category, x.DisplayOrder });
    }
}
