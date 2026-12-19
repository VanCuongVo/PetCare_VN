using PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Common.Mappings;

public static class MedicalRecordMapping
{
    public static MedicalRecordResponse ToResponse(this MedicalRecord record, MedicalRecordType? recordType = null)
    {
        var type = recordType ?? record.RecordType;
        return new()
        {
            Id = record.Id,
            PetId = record.PetId,
            RecordTypeId = record.RecordTypeId,
            RecordTypeCode = type.Code,
            RecordTypeName = type.Name,
            RecordTypeIconUrl = type.IconUrl,
            RecordTypeColorHex = type.ColorHex,
            Title = record.Title,
            EventDate = record.EventDate,
            NextDueDate = record.NextDueDate,
            ClinicName = record.ClinicName,
            VeterinarianName = record.VeterinarianName,
            Notes = record.Notes,
            AttachmentUrl = record.AttachmentUrl,
            IsCompleted = record.IsCompleted,
            CompletedAt = record.CompletedAt,
            Status = record.Status,
            CreatedAt = record.CreatedAt,
            UpdatedAt = record.UpdatedAt
        };
    }

    public static PetShareProfileResponse ToResponse(this PetShareProfile shareProfile, string baseUrl)
    {
        var trimmedBase = baseUrl.TrimEnd('/');
        return new()
        {
            PetId = shareProfile.PetId,
            ShareToken = shareProfile.ShareToken,
            ShareUrl = string.IsNullOrWhiteSpace(shareProfile.ShareToken)
                ? null
                : $"{trimmedBase}/p/{shareProfile.ShareToken}",
            Status = shareProfile.Status,
            ShowOwnerName = shareProfile.ShowOwnerName,
            ShowOwnerPhone = shareProfile.ShowOwnerPhone,
            ShowCheckupHistory = shareProfile.ShowCheckupHistory,
            ViewCount = shareProfile.ViewCount,
            LastViewedAt = shareProfile.LastViewedAt,
            UpdatedAt = shareProfile.UpdatedAt
        };
    }
}
