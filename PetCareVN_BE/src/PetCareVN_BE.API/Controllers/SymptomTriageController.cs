using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.DTOs.SymptomTriage;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize]
public class SymptomTriageController : BaseApiController
{
    private readonly ISymptomTriageService _service;

    public SymptomTriageController(ISymptomTriageService service)
    {
        _service = service;
    }

    [HttpGet("/api/symptom-triage/quota")]
    public async Task<IActionResult> GetQuota(CancellationToken ct = default)
        => FromApiResponse(await _service.GetQuotaAsync(User.GetUserId(), ct));

    [HttpGet("/api/pets/{petId:guid}/symptom-triage")]
    public async Task<IActionResult> GetHistory(Guid petId, CancellationToken ct = default)
        => FromApiResponse(await _service.GetHistoryAsync(User.GetUserId(), petId, ct));

    [HttpPost("/api/pets/{petId:guid}/symptom-triage")]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> Analyze(
        Guid petId,
        [FromForm] string? symptoms,
        IFormFile? image,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        if (image is not null && image.Length > 0)
        {
            await using var stream = image.OpenReadStream();
            return FromApiResponse(await _service.AnalyzePetSymptomsAsync(
                userId,
                petId,
                symptoms ?? string.Empty,
                stream,
                image.FileName,
                image.ContentType,
                ct));
        }

        return FromApiResponse(await _service.AnalyzePetSymptomsAsync(
            userId,
            petId,
            symptoms ?? string.Empty,
            null,
            null,
            null,
            ct));
    }
}

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/symptom-triage-configs")]
public class AdminSymptomTriageConfigsController : BaseApiController
{
    private readonly ISymptomTriageService _service;

    public AdminSymptomTriageConfigsController(ISymptomTriageService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll(CancellationToken ct = default)
        => FromApiResponse(await _service.AdminGetConfigsAsync(ct));

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(
        Guid id,
        [FromBody] UpdateSymptomTriageConfigRequest request,
        CancellationToken ct = default)
        => FromApiResponse(await _service.AdminUpdateConfigAsync(id, request, ct));
}
