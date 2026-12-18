using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class PetSpeciesConfiguration : IEntityTypeConfiguration<PetSpecies>
{
    public static readonly Guid DogSpeciesId = Guid.Parse("11111111-1111-1111-1111-111111111101");
    public static readonly Guid CatSpeciesId = Guid.Parse("11111111-1111-1111-1111-111111111102");
    private static readonly DateTime SeedCreatedAt = new(2026, 12, 8, 0, 0, 0, DateTimeKind.Utc);

    public void Configure(EntityTypeBuilder<PetSpecies> builder)
    {
        builder.ToTable("PetSpecies");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Code)
            .IsRequired()
            .HasMaxLength(30);

        builder.HasIndex(x => x.Code)
            .IsUnique();

        builder.Property(x => x.Name)
            .IsRequired()
            .HasMaxLength(100);

        builder.HasIndex(x => x.Name)
            .IsUnique();

        builder.Property(x => x.IconUrl)
            .HasMaxLength(500);

        builder.Property(x => x.DisplayOrder)
            .IsRequired()
            .HasDefaultValue(0);

        builder.Property(x => x.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(CatalogStatus.Active);

        builder.HasIndex(x => new { x.Status, x.DisplayOrder });

        builder.Property(x => x.CreatedAt)
            .IsRequired();

        builder.HasData(
            new PetSpecies
            {
                Id = DogSpeciesId,
                Code = "DOG",
                Name = "Chó",
                DisplayOrder = 1,
                Status = CatalogStatus.Active,
                CreatedAt = SeedCreatedAt
            },
            new PetSpecies
            {
                Id = CatSpeciesId,
                Code = "CAT",
                Name = "Mèo",
                DisplayOrder = 2,
                Status = CatalogStatus.Active,
                CreatedAt = SeedCreatedAt
            });
    }
}
