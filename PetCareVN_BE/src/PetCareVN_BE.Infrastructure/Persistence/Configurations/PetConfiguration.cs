using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class PetConfiguration : IEntityTypeConfiguration<Pet>
{
    public void Configure(EntityTypeBuilder<Pet> builder)
    {
        builder.ToTable("Pets");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.UserId)
            .IsRequired();

        builder.Property(x => x.BreedId)
            .IsRequired();

        builder.Property(x => x.CustomBreedName)
            .HasMaxLength(100);

        builder.Property(x => x.Name)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(x => x.Gender)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(PetGender.Unknown);

        builder.Property(x => x.DateOfBirth)
            .HasColumnType("date");

        builder.Property(x => x.IsBirthDateEstimated)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(x => x.WeightKg)
            .HasPrecision(5, 2);

        builder.Property(x => x.IsNeutered)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(x => x.Allergies)
            .HasMaxLength(500);

        builder.Property(x => x.MedicalConditions)
            .HasMaxLength(1000);

        builder.Property(x => x.AvatarUrl)
            .HasMaxLength(500);

        builder.Property(x => x.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(PetStatus.Active);

        builder.Property(x => x.CreatedAt)
            .IsRequired();

        builder.HasIndex(x => new { x.UserId, x.Status });
        builder.HasIndex(x => x.BreedId);

        builder.HasOne(x => x.User)
            .WithMany(u => u.Pets)
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(x => x.Breed)
            .WithMany(b => b.Pets)
            .HasForeignKey(x => x.BreedId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
