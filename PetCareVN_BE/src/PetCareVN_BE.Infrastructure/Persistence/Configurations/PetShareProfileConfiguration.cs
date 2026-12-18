using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class PetShareProfileConfiguration : IEntityTypeConfiguration<PetShareProfile>
{
    public void Configure(EntityTypeBuilder<PetShareProfile> builder)
    {
        builder.ToTable("PetShareProfiles");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.PetId)
            .IsRequired();

        builder.HasIndex(x => x.PetId)
            .IsUnique();

        builder.Property(x => x.ShareToken)
            .IsRequired()
            .HasMaxLength(64);

        builder.HasIndex(x => x.ShareToken)
            .IsUnique();

        builder.Property(x => x.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(ShareProfileStatus.Disabled);

        builder.Property(x => x.ShowOwnerName)
            .IsRequired()
            .HasDefaultValue(true);

        builder.Property(x => x.ShowOwnerPhone)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(x => x.ShowCheckupHistory)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(x => x.ViewCount)
            .IsRequired()
            .HasDefaultValue(0);

        builder.Property(x => x.CreatedAt)
            .IsRequired();

        builder.HasOne(x => x.Pet)
            .WithOne(p => p.ShareProfile)
            .HasForeignKey<PetShareProfile>(x => x.PetId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
