using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IMedicalRecordService
{
    Task<ApiResponse<PagedResponse<MedicalRecordResponse>>> GetTimelineAsync(
        Guid userId,
        Guid petId,
        MedicalRecordQueryRequest query,
        CancellationToken ct = default);

    Task<ApiResponse<MedicalRecordResponse>> GetByIdAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default);

    Task<ApiResponse<MedicalRecordResponse>> CreateAsync(
        Guid userId,
        Guid petId,
        CreateMedicalRecordRequest request,
        CancellationToken ct = default);

    Task<ApiResponse<OcrExtractResponse>> ScanOcrAsync(
        Guid userId,
        Guid petId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default);

    Task<ApiResponse<List<MedicalRecordResponse>>> BatchCreateAsync(
        Guid userId,
        Guid petId,
        List<CreateMedicalRecordRequest> items,
        Stream? attachmentStream = null,
        string? attachmentFileName = null,
        string? attachmentContentType = null,
        CancellationToken ct = default);

    Task<ApiResponse<MedicalRecordResponse>> UpdateAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        UpdateMedicalRecordRequest request,
        CancellationToken ct = default);

    Task<ApiResponse<MedicalRecordAttachmentResponse>> UploadAttachmentAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default);

    Task<ApiResponse<MedicalRecordResponse>> ToggleCompleteAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default);

    Task<ApiResponse> DeleteAsync(
        Guid userId,
        Guid petId,
        Guid recordId,
        CancellationToken ct = default);
}
