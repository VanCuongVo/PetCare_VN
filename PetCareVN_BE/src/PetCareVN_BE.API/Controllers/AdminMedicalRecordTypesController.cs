using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/medical-record-types")]
public class AdminMedicalRecordTypesController : BaseApiController
{
    private readonly IMedicalRecordTypeService _medicalRecordTypeService;

    public AdminMedicalRecordTypesController(IMedicalRecordTypeService medicalRecordTypeService)
    {
        _medicalRecordTypeService = medicalRecordTypeService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<MedicalRecordTypeResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetTypes([FromQuery] CatalogStatus? status = null, CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.GetAdminTypesAsync(status, ct);
        return FromApiResponse(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordTypeResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> CreateType([FromBody] CreateMedicalRecordTypeRequest request, CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.CreateTypeAsync(request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("{typeId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordTypeResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> UpdateType(
        Guid typeId,
        [FromBody] UpdateMedicalRecordTypeRequest request,
        CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.UpdateTypeAsync(typeId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{typeId:guid}/status")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordTypeResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateTypeStatus(
        Guid typeId,
        [FromBody] UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.UpdateTypeStatusAsync(typeId, request, ct);
        return FromApiResponse(response);
    }

    [HttpDelete("{typeId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> DeleteType(Guid typeId, CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.DeleteTypeAsync(typeId, ct);
        return FromApiResponse(response);
    }
}
