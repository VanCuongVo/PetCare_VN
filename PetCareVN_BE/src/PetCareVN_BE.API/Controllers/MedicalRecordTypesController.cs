using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecordTypes.Responses;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.API.Controllers;

[Route("api/medical-record-types")]
public class MedicalRecordTypesController : BaseApiController
{
    private readonly IMedicalRecordTypeService _medicalRecordTypeService;

    public MedicalRecordTypesController(IMedicalRecordTypeService medicalRecordTypeService)
    {
        _medicalRecordTypeService = medicalRecordTypeService;
    }

    [AllowAnonymous]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<MedicalRecordTypeResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetActiveTypes(CancellationToken ct = default)
    {
        var response = await _medicalRecordTypeService.GetActiveTypesAsync(ct);
        return FromApiResponse(response);
    }
}
