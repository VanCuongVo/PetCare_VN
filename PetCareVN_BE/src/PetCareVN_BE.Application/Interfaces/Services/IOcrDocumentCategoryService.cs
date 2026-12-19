using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Requests;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Responses;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IOcrDocumentCategoryService
{
    Task<ApiResponse<List<OcrDocumentCategoryResponse>>> GetAllAsync(CancellationToken ct = default);
    Task<ApiResponse<OcrDocumentCategoryResponse>> CreateAsync(CreateOcrDocumentCategoryRequest request, CancellationToken ct = default);
    Task<ApiResponse<OcrDocumentCategoryResponse>> UpdateAsync(Guid id, UpdateOcrDocumentCategoryRequest request, CancellationToken ct = default);
    Task<ApiResponse<OcrDocumentCategoryResponse>> ToggleActiveAsync(Guid id, CancellationToken ct = default);
    Task<ApiResponse<OcrDocumentCategoryResponse>> ToggleAllowedAsync(Guid id, CancellationToken ct = default);
    Task<ApiResponse> DeleteAsync(Guid id, CancellationToken ct = default);
}
