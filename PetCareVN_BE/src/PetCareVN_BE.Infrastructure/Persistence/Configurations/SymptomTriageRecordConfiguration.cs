using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.Persistence.Configurations;

public class SymptomTriageRecordConfiguration : IEntityTypeConfiguration<SymptomTriageRecord>
{
    public void Configure(EntityTypeBuilder<SymptomTriageRecord> builder)
    {
        builder.ToTable("SymptomTriageRecords");
        builder.HasKey(x => x.Id);

        builder.Property(x => x.SymptomsText).IsRequired();
        builder.Property(x => x.AttachmentUrl).HasMaxLength(500);
        builder.Property(x => x.RiskLevel).IsRequired().HasMaxLength(20);
        builder.Property(x => x.Summary).IsRequired().HasMaxLength(600);
        builder.Property(x => x.PossibleCausesJson).IsRequired().HasColumnType("jsonb");
        builder.Property(x => x.HomeCareTipsJson).IsRequired().HasColumnType("jsonb");
        builder.Property(x => x.RedFlagsJson).IsRequired().HasColumnType("jsonb");
        builder.Property(x => x.MatchedToxicityCodesJson).IsRequired().HasColumnType("jsonb");
        builder.Property(x => x.QuotaSource).IsRequired().HasMaxLength(20).HasDefaultValue("FREE_MONTHLY");
        builder.Property(x => x.ModelUsed).IsRequired().HasMaxLength(100);
        builder.Property(x => x.CreatedAt).IsRequired();

        builder.HasIndex(x => new { x.UserId, x.PetId, x.CreatedAt });

        builder.HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(x => x.Pet)
            .WithMany()
            .HasForeignKey(x => x.PetId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
