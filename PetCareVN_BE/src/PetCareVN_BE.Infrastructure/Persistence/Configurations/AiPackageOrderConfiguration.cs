using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class AiPackageOrderConfiguration : IEntityTypeConfiguration<AiPackageOrder>
{
    public void Configure(EntityTypeBuilder<AiPackageOrder> builder)
    {
        builder.ToTable("AiPackageOrders");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.OrderCode).IsRequired().HasMaxLength(40);
        builder.HasIndex(x => x.OrderCode).IsUnique();
        builder.Property(x => x.AmountVnd).HasColumnType("numeric(14,2)").IsRequired();
        builder.Property(x => x.PaymentMethod).IsRequired().HasMaxLength(20).HasDefaultValue("VIETQR");
        builder.Property(x => x.Status).IsRequired().HasMaxLength(20).HasDefaultValue("PENDING");
        builder.Property(x => x.ExternalTxnId).HasMaxLength(120);
        builder.Property(x => x.CreatedAt).IsRequired();
        builder.HasIndex(x => new { x.UserId, x.Status, x.CreatedAt });

        builder.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        builder.HasOne(x => x.Package).WithMany().HasForeignKey(x => x.PackageId).OnDelete(DeleteBehavior.Restrict);
    }
}
