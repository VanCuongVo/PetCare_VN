namespace PetCareVN_BE.Application.Interfaces.Services;

public sealed record OcrRecordTypeContext(Guid Id, string Code, string Name);

public sealed record OcrRawExtractedItem(
    string RecordTypeCode,
    string Title,
    DateOnly? EventDate,
    DateOnly? NextDueDate,
    string? ClinicName,
    string? VeterinarianName,
    string? Notes,
    double Confidence,
    List<string> LowConfidenceFields);

public sealed record OcrRawExtractionResult(
    List<string> Warnings,
    List<OcrRawExtractedItem> Items,
    string? DocumentCategoryCode = null,
    string? DocumentCategoryName = null,
    bool IsAllowedDocument = true,
    string? RejectReason = null);

public interface IMedicalOcrService
{
    Task<OcrRawExtractionResult> ExtractMedicalRecordsAsync(
        byte[] imageBytes,
        string mimeType,
        string speciesName,
        IReadOnlyList<OcrRecordTypeContext> availableRecordTypes,
        CancellationToken ct = default);
}
