using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class UserAiSubscriptionConfiguration : IEntityTypeConfiguration<UserAiSubscription>
{
    public void Configure(EntityTypeBuilder<UserAiSubscription> builder)
    {
        builder.ToTable("UserAiSubscriptions");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.Status).IsRequired().HasMaxLength(20).HasDefaultValue("ACTIVE");
        builder.Property(x => x.CreatedAt).IsRequired();
        builder.HasIndex(x => new { x.UserId, x.Status, x.EndAt });

        builder.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        builder.HasOne(x => x.Package).WithMany().HasForeignKey(x => x.PackageId).OnDelete(DeleteBehavior.Restrict);
    }
}
