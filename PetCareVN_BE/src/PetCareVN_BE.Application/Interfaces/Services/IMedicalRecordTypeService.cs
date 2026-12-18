using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IMedicalRecordTypeService
{
    // User / App endpoint (Active only, cached)
    Task<ApiResponse<List<MedicalRecordTypeResponse>>> GetActiveTypesAsync(CancellationToken ct = default);

    // Admin endpoints
    Task<ApiResponse<List<MedicalRecordTypeResponse>>> GetAdminTypesAsync(CatalogStatus? status = null, CancellationToken ct = default);
    Task<ApiResponse<MedicalRecordTypeResponse>> CreateTypeAsync(CreateMedicalRecordTypeRequest request, CancellationToken ct = default);
    Task<ApiResponse<MedicalRecordTypeResponse>> UpdateTypeAsync(Guid typeId, UpdateMedicalRecordTypeRequest request, CancellationToken ct = default);
    Task<ApiResponse<MedicalRecordTypeResponse>> UpdateTypeStatusAsync(Guid typeId, UpdateCatalogStatusRequest request, CancellationToken ct = default);
    Task<ApiResponse> DeleteTypeAsync(Guid typeId, CancellationToken ct = default);
}
