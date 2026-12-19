using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.DTOs.Toxicity;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[AllowAnonymous]
[Route("api/toxicity")]
public class ToxicityController : BaseApiController
{
    private readonly IToxicityService _service;

    public ToxicityController(IToxicityService service)
    {
        _service = service;
    }

    [HttpGet("sync")]
    public async Task<IActionResult> Sync([FromQuery] int clientVersion = 0, CancellationToken ct = default)
        => FromApiResponse(await _service.SyncAsync(clientVersion, ct));

    [HttpGet]
    public async Task<IActionResult> Search(
        [FromQuery] string? q,
        [FromQuery] string? category,
        [FromQuery] string? species,
        [FromQuery] string? riskLevel,
        CancellationToken ct = default)
        => FromApiResponse(await _service.SearchAsync(q, category, species, riskLevel, ct));
}

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/toxicity")]
public class AdminToxicityController : BaseApiController
{
    private readonly IToxicityService _service;

    public AdminToxicityController(IToxicityService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll(CancellationToken ct = default)
        => FromApiResponse(await _service.AdminGetAllAsync(ct));

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] UpsertToxicityItemRequest request, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminCreateAsync(request, ct));

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpsertToxicityItemRequest request, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminUpdateAsync(id, request, ct));

    [HttpPatch("{id:guid}/toggle-active")]
    public async Task<IActionResult> ToggleActive(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminToggleActiveAsync(id, ct));

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminDeleteAsync(id, ct));
}
