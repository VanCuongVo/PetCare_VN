using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PetCatalog.Responses;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.API.Controllers;

[Route("api/pet-species")]
public class PetCatalogController : BaseApiController
{
    private readonly IPetCatalogService _petCatalogService;

    public PetCatalogController(IPetCatalogService petCatalogService)
    {
        _petCatalogService = petCatalogService;
    }

    [AllowAnonymous]
    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<PetSpeciesResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetActiveSpecies([FromQuery] bool includeBreeds = false, CancellationToken ct = default)
    {
        var response = await _petCatalogService.GetActiveSpeciesAsync(includeBreeds, ct);
        return FromApiResponse(response);
    }

    [AllowAnonymous]
    [HttpGet("{speciesId:guid}/breeds")]
    [ProducesResponseType(typeof(ApiResponse<List<PetBreedResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetActiveBreedsBySpecies(
        Guid speciesId,
        [FromQuery] string? keyword = null,
        CancellationToken ct = default)
    {
        var response = await _petCatalogService.GetActiveBreedsBySpeciesAsync(speciesId, keyword, ct);
        return FromApiResponse(response);
    }
}
