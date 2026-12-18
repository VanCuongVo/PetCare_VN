using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class MedicalRecordTypeConfiguration : IEntityTypeConfiguration<MedicalRecordType>
{
    private static readonly DateTime SeedCreatedAt = new(2026, 12, 8, 0, 0, 0, DateTimeKind.Utc);

    public void Configure(EntityTypeBuilder<MedicalRecordType> builder)
    {
        builder.ToTable("MedicalRecordTypes");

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

        builder.Property(x => x.ColorHex)
            .HasMaxLength(20);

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
            CreateSeed("33333333-3333-3333-3333-333333333301", "VACCINATION", "Tiêm phòng", "#22C55E", 1),
            CreateSeed("33333333-3333-3333-3333-333333333302", "DEWORMING", "Tẩy giun", "#F59E0B", 2),
            CreateSeed("33333333-3333-3333-3333-333333333303", "CHECKUP", "Khám bệnh", "#3B82F6", 3),
            CreateSeed("33333333-3333-3333-3333-333333333304", "SURGERY", "Phẫu thuật", "#EF4444", 4),
            CreateSeed("33333333-3333-3333-3333-333333333305", "OTHER", "Khác", "#6B7280", 5));
    }

    private static MedicalRecordType CreateSeed(string id, string code, string name, string colorHex, int order) =>
        new()
        {
            Id = Guid.Parse(id),
            Code = code,
            Name = name,
            ColorHex = colorHex,
            DisplayOrder = order,
            Status = CatalogStatus.Active,
            CreatedAt = SeedCreatedAt
        };
}
