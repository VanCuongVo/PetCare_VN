using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class SystemMetaConfiguration : IEntityTypeConfiguration<SystemMeta>
{
    public void Configure(EntityTypeBuilder<SystemMeta> builder)
    {
        builder.ToTable("SystemMeta");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.Key).IsRequired().HasMaxLength(100);
        builder.HasIndex(x => x.Key).IsUnique();
        builder.Property(x => x.Value).IsRequired().HasMaxLength(500);
        builder.Property(x => x.CreatedAt).IsRequired();
    }
}
