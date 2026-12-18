namespace PetCareVN_BE.Application.DTOs.MedicalRecords.Requests;

public class MedicalRecordQueryRequest
{
    public List<Guid>? RecordTypeId { get; set; }
    public DateOnly? FromDate { get; set; }
    public DateOnly? ToDate { get; set; }
    public string? Keyword { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}
