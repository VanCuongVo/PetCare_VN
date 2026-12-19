using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class UserAiWalletConfiguration : IEntityTypeConfiguration<UserAiWallet>
{
    public void Configure(EntityTypeBuilder<UserAiWallet> builder)
    {
        builder.ToTable("UserAiWallets");
        builder.HasKey(x => x.Id);

        builder.HasIndex(x => x.UserId).IsUnique();
        builder.Property(x => x.BonusCredits).IsRequired().HasDefaultValue(0);
        builder.Property(x => x.TotalPurchasedCredits).IsRequired().HasDefaultValue(0);
        builder.Property(x => x.CreatedAt).IsRequired();

        builder.HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
