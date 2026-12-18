using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Requests;
using PetCareVN_BE.Application.DTOs.OcrConfigurations.Responses;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/ocr-configurations")]
public class AdminOcrConfigurationsController : BaseApiController
{
    private readonly IOcrConfigurationService _ocrConfigurationService;

    public AdminOcrConfigurationsController(IOcrConfigurationService ocrConfigurationService)
    {
        _ocrConfigurationService = ocrConfigurationService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<OcrConfigurationResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAll(CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.GetAllAsync(ct);
        return FromApiResponse(response);
    }

    [HttpGet("active")]
    [ProducesResponseType(typeof(ApiResponse<OcrConfigurationResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetActive(CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.GetActiveAsync(ct);
        return FromApiResponse(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<OcrConfigurationResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Create(
        [FromBody] CreateOcrConfigurationRequest request,
        CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.CreateAsync(request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("{configId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<OcrConfigurationResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Update(
        Guid configId,
        [FromBody] UpdateOcrConfigurationRequest request,
        CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.UpdateAsync(configId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{configId:guid}/activate")]
    [ProducesResponseType(typeof(ApiResponse<OcrConfigurationResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Activate(Guid configId, CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.ActivateAsync(configId, ct);
        return FromApiResponse(response);
    }

    [HttpDelete("{configId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Delete(Guid configId, CancellationToken ct = default)
    {
        var response = await _ocrConfigurationService.DeleteAsync(configId, ct);
        return FromApiResponse(response);
    }
}
