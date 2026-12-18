using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class PetBreedConfiguration : IEntityTypeConfiguration<PetBreed>
{
    private static readonly DateTime SeedCreatedAt = new(2026, 12, 8, 0, 0, 0, DateTimeKind.Utc);

    public void Configure(EntityTypeBuilder<PetBreed> builder)
    {
        builder.ToTable("PetBreeds");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.SpeciesId)
            .IsRequired();

        builder.Property(x => x.Name)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(x => x.DisplayOrder)
            .IsRequired()
            .HasDefaultValue(0);

        builder.Property(x => x.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(CatalogStatus.Active);

        builder.HasIndex(x => new { x.SpeciesId, x.Name })
            .IsUnique();

        builder.HasIndex(x => new { x.SpeciesId, x.Status, x.DisplayOrder });

        builder.Property(x => x.CreatedAt)
            .IsRequired();

        builder.HasOne(x => x.Species)
            .WithMany(s => s.Breeds)
            .HasForeignKey(x => x.SpeciesId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasData(
            // Dog breeds
            CreateSeed("22222222-2222-2222-2222-222222220101", PetSpeciesConfiguration.DogSpeciesId, "Poodle", 1),
            CreateSeed("22222222-2222-2222-2222-222222220102", PetSpeciesConfiguration.DogSpeciesId, "Corgi", 2),
            CreateSeed("22222222-2222-2222-2222-222222220103", PetSpeciesConfiguration.DogSpeciesId, "Phốc sóc (Pomeranian)", 3),
            CreateSeed("22222222-2222-2222-2222-222222220104", PetSpeciesConfiguration.DogSpeciesId, "Shiba Inu", 4),
            CreateSeed("22222222-2222-2222-2222-222222220105", PetSpeciesConfiguration.DogSpeciesId, "Golden Retriever", 5),
            CreateSeed("22222222-2222-2222-2222-222222220106", PetSpeciesConfiguration.DogSpeciesId, "Husky", 6),
            CreateSeed("22222222-2222-2222-2222-222222220107", PetSpeciesConfiguration.DogSpeciesId, "Alaska", 7),
            CreateSeed("22222222-2222-2222-2222-222222220108", PetSpeciesConfiguration.DogSpeciesId, "Pug", 8),
            CreateSeed("22222222-2222-2222-2222-222222220109", PetSpeciesConfiguration.DogSpeciesId, "Chihuahua", 9),
            CreateSeed("22222222-2222-2222-2222-222222220110", PetSpeciesConfiguration.DogSpeciesId, "Becgie (German Shepherd)", 10),
            CreateSeed("22222222-2222-2222-2222-222222220111", PetSpeciesConfiguration.DogSpeciesId, "Chó ta / Lai", 98),
            CreateSeed("22222222-2222-2222-2222-222222220112", PetSpeciesConfiguration.DogSpeciesId, "Khác", 99),

            // Cat breeds
            CreateSeed("22222222-2222-2222-2222-222222220201", PetSpeciesConfiguration.CatSpeciesId, "Mèo Anh lông ngắn (ALN)", 1),
            CreateSeed("22222222-2222-2222-2222-222222220202", PetSpeciesConfiguration.CatSpeciesId, "Mèo Anh lông dài (ALD)", 2),
            CreateSeed("22222222-2222-2222-2222-222222220203", PetSpeciesConfiguration.CatSpeciesId, "Mèo Ba Tư", 3),
            CreateSeed("22222222-2222-2222-2222-222222220204", PetSpeciesConfiguration.CatSpeciesId, "Mèo tai cụp (Scottish Fold)", 4),
            CreateSeed("22222222-2222-2222-2222-222222220205", PetSpeciesConfiguration.CatSpeciesId, "Mèo Munchkin", 5),
            CreateSeed("22222222-2222-2222-2222-222222220206", PetSpeciesConfiguration.CatSpeciesId, "Mèo Ragdoll", 6),
            CreateSeed("22222222-2222-2222-2222-222222220207", PetSpeciesConfiguration.CatSpeciesId, "Mèo Sphynx", 7),
            CreateSeed("22222222-2222-2222-2222-222222220208", PetSpeciesConfiguration.CatSpeciesId, "Mèo ta / Mướp / Tam thể", 98),
            CreateSeed("22222222-2222-2222-2222-222222220209", PetSpeciesConfiguration.CatSpeciesId, "Khác", 99));
    }

    private static PetBreed CreateSeed(string id, Guid speciesId, string name, int order) =>
        new()
        {
            Id = Guid.Parse(id),
            SpeciesId = speciesId,
            Name = name,
            DisplayOrder = order,
            Status = CatalogStatus.Active,
            CreatedAt = SeedCreatedAt
        };
}
