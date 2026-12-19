using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Requests;
using PetCareVN_BE.Application.DTOs.OcrDocumentCategories.Responses;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/ocr-document-categories")]
public class AdminOcrDocumentCategoriesController : BaseApiController
{
    private readonly IOcrDocumentCategoryService _service;

    public AdminOcrDocumentCategoriesController(IOcrDocumentCategoryService service)
    {
        _service = service;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<OcrDocumentCategoryResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAll(CancellationToken ct = default)
    {
        var response = await _service.GetAllAsync(ct);
        return FromApiResponse(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<OcrDocumentCategoryResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Create(
        [FromBody] CreateOcrDocumentCategoryRequest request,
        CancellationToken ct = default)
    {
        var response = await _service.CreateAsync(request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("{id:guid}")]
    [ProducesResponseType(typeof(ApiResponse<OcrDocumentCategoryResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Update(
        Guid id,
        [FromBody] UpdateOcrDocumentCategoryRequest request,
        CancellationToken ct = default)
    {
        var response = await _service.UpdateAsync(id, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{id:guid}/toggle-active")]
    [ProducesResponseType(typeof(ApiResponse<OcrDocumentCategoryResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ToggleActive(Guid id, CancellationToken ct = default)
    {
        var response = await _service.ToggleActiveAsync(id, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{id:guid}/toggle-allowed")]
    [ProducesResponseType(typeof(ApiResponse<OcrDocumentCategoryResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ToggleAllowed(Guid id, CancellationToken ct = default)
    {
        var response = await _service.ToggleAllowedAsync(id, ct);
        return FromApiResponse(response);
    }

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct = default)
    {
        var response = await _service.DeleteAsync(id, ct);
        return FromApiResponse(response);
    }
}
