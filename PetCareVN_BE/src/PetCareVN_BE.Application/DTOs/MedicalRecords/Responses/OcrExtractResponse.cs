namespace PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;

public class OcrExtractResponse
{
    public string? DocumentCategoryCode { get; set; }
    public string? DocumentCategoryName { get; set; }
    public List<string> Warnings { get; set; } = new();
    public List<OcrExtractedItemResponse> Items { get; set; } = new();
}

public class OcrExtractedItemResponse
{
    public Guid RecordTypeId { get; set; }
    public string RecordTypeCode { get; set; } = string.Empty;
    public string RecordTypeName { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public DateOnly? EventDate { get; set; }
    public DateOnly? NextDueDate { get; set; }
    public string? ClinicName { get; set; }
    public string? VeterinarianName { get; set; }
    public string? Notes { get; set; }
    public double Confidence { get; set; }
    public List<string> LowConfidenceFields { get; set; } = new();
}
