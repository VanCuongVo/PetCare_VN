using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Pets.Requests;
using PetCareVN_BE.Application.DTOs.Pets.Responses;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize]
[Route("api/pets")]
public class PetsController : BaseApiController
{
    private readonly IPetService _petService;

    public PetsController(IPetService petService)
    {
        _petService = petService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<PetSummaryResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetMyPets([FromQuery] PetStatus? status = null, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.GetMyPetsAsync(userId, status, ct);
        return FromApiResponse(response);
    }

    [HttpGet("{petId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<PetDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetMyPetById(Guid petId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.GetMyPetByIdAsync(userId, petId, ct);
        return FromApiResponse(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<PetDetailResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreatePet([FromBody] CreatePetRequest request, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.CreatePetAsync(userId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("{petId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<PetDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdatePet(
        Guid petId,
        [FromBody] UpdatePetRequest request,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.UpdatePetAsync(userId, petId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{petId:guid}/status")]
    [ProducesResponseType(typeof(ApiResponse<PetDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdatePetStatus(
        Guid petId,
        [FromBody] UpdatePetStatusRequest request,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.UpdatePetStatusAsync(userId, petId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPost("{petId:guid}/avatar")]
    [Consumes("multipart/form-data")]
    [ProducesResponseType(typeof(ApiResponse<PetAvatarResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UploadPetAvatar(
        Guid petId,
        IFormFile? file,
        CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.FileRequired,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        var userId = User.GetUserId();
        await using var stream = file.OpenReadStream();
        var response = await _petService.UploadPetAvatarAsync(
            userId,
            petId,
            stream,
            file.FileName,
            file.ContentType,
            ct);

        return FromApiResponse(response);
    }

    [HttpDelete("{petId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeletePet(Guid petId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _petService.DeletePetAsync(userId, petId, ct);
        return FromApiResponse(response);
    }
}
