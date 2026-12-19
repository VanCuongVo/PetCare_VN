using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class MedicalRecordConfiguration : IEntityTypeConfiguration<MedicalRecord>
{
    public void Configure(EntityTypeBuilder<MedicalRecord> builder)
    {
        builder.ToTable("MedicalRecords");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.PetId)
            .IsRequired();

        builder.Property(x => x.RecordTypeId)
            .IsRequired();

        builder.Property(x => x.Title)
            .IsRequired()
            .HasMaxLength(200);

        builder.Property(x => x.EventDate)
            .IsRequired()
            .HasColumnType("date");

        builder.Property(x => x.NextDueDate)
            .HasColumnType("date");

        builder.Property(x => x.ClinicName)
            .HasMaxLength(200);

        builder.Property(x => x.VeterinarianName)
            .HasMaxLength(100);

        builder.Property(x => x.Notes)
            .HasMaxLength(2000);

        builder.Property(x => x.AttachmentUrl)
            .HasMaxLength(500);

        builder.Property(x => x.IsCompleted)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(x => x.CompletedAt);

        builder.Property(x => x.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(20)
            .HasDefaultValue(RecordStatus.Active);

        builder.Property(x => x.CreatedAt)
            .IsRequired();

        builder.HasIndex(x => new { x.PetId, x.Status, x.EventDate });
        builder.HasIndex(x => new { x.PetId, x.RecordTypeId, x.EventDate });
        builder.HasIndex(x => x.NextDueDate)
            .HasFilter("\"NextDueDate\" IS NOT NULL AND \"Status\" = 'Active'");

        builder.HasOne(x => x.Pet)
            .WithMany(p => p.MedicalRecords)
            .HasForeignKey(x => x.PetId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(x => x.RecordType)
            .WithMany(t => t.MedicalRecords)
            .HasForeignKey(x => x.RecordTypeId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}
