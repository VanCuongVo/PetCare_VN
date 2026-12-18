using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PetCatalog.Requests;
using PetCareVN_BE.Application.DTOs.PetCatalog.Responses;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin")]
public class AdminPetCatalogController : BaseApiController
{
    private readonly IPetCatalogService _petCatalogService;

    public AdminPetCatalogController(IPetCatalogService petCatalogService)
    {
        _petCatalogService = petCatalogService;
    }

    // ==================== Pet Species ====================

    [HttpGet("pet-species")]
    [ProducesResponseType(typeof(ApiResponse<List<PetSpeciesResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetSpecies([FromQuery] CatalogStatus? status = null, CancellationToken ct = default)
    {
        var response = await _petCatalogService.GetAdminSpeciesAsync(status, ct);
        return FromApiResponse(response);
    }

    [HttpPost("pet-species")]
    [ProducesResponseType(typeof(ApiResponse<PetSpeciesResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> CreateSpecies([FromBody] CreatePetSpeciesRequest request, CancellationToken ct = default)
    {
        var response = await _petCatalogService.CreateSpeciesAsync(request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("pet-species/{speciesId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<PetSpeciesResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> UpdateSpecies(
        Guid speciesId,
        [FromBody] UpdatePetSpeciesRequest request,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.UpdateSpeciesAsync(speciesId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("pet-species/{speciesId:guid}/status")]
    [ProducesResponseType(typeof(ApiResponse<PetSpeciesResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateSpeciesStatus(
        Guid speciesId,
        [FromBody] UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.UpdateSpeciesStatusAsync(speciesId, request, ct);
        return FromApiResponse(response);
    }

    [HttpDelete("pet-species/{speciesId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> DeleteSpecies(Guid speciesId, CancellationToken ct = default)
    {
        var response = await _petCatalogService.DeleteSpeciesAsync(speciesId, ct);
        return FromApiResponse(response);
    }

    // ==================== Pet Breeds ====================

    [HttpGet("pet-breeds")]
    [ProducesResponseType(typeof(ApiResponse<List<PetBreedResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetBreeds(
        [FromQuery] Guid? speciesId = null,
        [FromQuery] string? keyword = null,
        [FromQuery] CatalogStatus? status = null,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.GetAdminBreedsAsync(speciesId, keyword, status, ct);
        return FromApiResponse(response);
    }

    [HttpPost("pet-breeds")]
    [ProducesResponseType(typeof(ApiResponse<PetBreedResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> CreateBreed([FromBody] CreatePetBreedRequest request, CancellationToken ct = default)
    {
        var response = await _petCatalogService.CreateBreedAsync(request, ct);
        return FromApiResponse(response);
    }

    [HttpPut("pet-breeds/{breedId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<PetBreedResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> UpdateBreed(
        Guid breedId,
        [FromBody] UpdatePetBreedRequest request,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.UpdateBreedAsync(breedId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPatch("pet-breeds/{breedId:guid}/status")]
    [ProducesResponseType(typeof(ApiResponse<PetBreedResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateBreedStatus(
        Guid breedId,
        [FromBody] UpdateCatalogStatusRequest request,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.UpdateBreedStatusAsync(breedId, request, ct);
        return FromApiResponse(response);
    }

    [HttpDelete("pet-breeds/{breedId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> DeleteBreed(Guid breedId, CancellationToken ct = default)
    {
        var response = await _petCatalogService.DeleteBreedAsync(breedId, ct);
        return FromApiResponse(response);
    }
}
