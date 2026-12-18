using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PublicProfile.Requests;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.API.Controllers;

[Authorize]
[Route("api/pets/{petId:guid}/share-profile")]
public class PetShareProfilesController : BaseApiController
{
    private readonly IPetShareService _petShareService;
    private readonly IConfiguration _configuration;

    public PetShareProfilesController(IPetShareService petShareService, IConfiguration configuration)
    {
        _petShareService = petShareService;
        _configuration = configuration;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<PetShareProfileResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetShareProfile(Guid petId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petShareService.GetShareProfileAsync(userId, petId, ResolvePublicBaseUrl(), ct);
        return FromApiResponse(response);
    }

    [HttpPut]
    [ProducesResponseType(typeof(ApiResponse<PetShareProfileResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpsertShareProfile(
        Guid petId,
        [FromBody] UpdatePetShareProfileRequest request,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petShareService.UpsertShareProfileAsync(userId, petId, request, ResolvePublicBaseUrl(), ct);
        return FromApiResponse(response);
    }

    [HttpPost("regenerate")]
    [ProducesResponseType(typeof(ApiResponse<PetShareProfileResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RegenerateToken(Guid petId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petShareService.RegenerateShareTokenAsync(userId, petId, ResolvePublicBaseUrl(), ct);
        return FromApiResponse(response);
    }

    private string ResolvePublicBaseUrl()
    {
        var configured = _configuration["PublicProfile:BaseUrl"];
        if (!string.IsNullOrWhiteSpace(configured))
        {
            return configured.TrimEnd('/');
        }

        return $"{Request.Scheme}://{Request.Host}";
    }
}
