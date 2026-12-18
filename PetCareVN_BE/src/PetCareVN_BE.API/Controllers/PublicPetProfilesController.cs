using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Rendering;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.API.Controllers;

[AllowAnonymous]
public class PublicPetProfilesController : BaseApiController
{
    private readonly IPetShareService _petShareService;

    public PublicPetProfilesController(IPetShareService petShareService)
    {
        _petShareService = petShareService;
    }

    [HttpGet("/api/public/pets/{shareToken}")]
    [ProducesResponseType(typeof(ApiResponse<PublicPetProfileResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status429TooManyRequests)]
    public async Task<IActionResult> GetPublicProfileJson(string shareToken, CancellationToken ct = default)
    {
        Response.Headers["X-Robots-Tag"] = "noindex, nofollow";
        var clientIp = ResolveClientIp();
        var response = await _petShareService.GetPublicProfileAsync(shareToken, clientIp, ct);
        return FromApiResponse(response);
    }

    [HttpGet("/p/{shareToken}")]
    [Produces("text/html")]
    [ProducesResponseType(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    [ProducesResponseType(StatusCodes.Status429TooManyRequests)]
    public async Task<IActionResult> GetPublicProfileHtml(string shareToken, CancellationToken ct = default)
    {
        Response.Headers["X-Robots-Tag"] = "noindex, nofollow";
        var clientIp = ResolveClientIp();
        var response = await _petShareService.GetPublicProfileAsync(shareToken, clientIp, ct);

        if (!response.Success || response.Data is null)
        {
            var title = response.StatusCode == StatusCodes.Status429TooManyRequests
                ? "Quá nhiều lượt truy cập"
                : "Không tìm thấy hồ sơ thú cưng";

            var errorHtml = PublicPetProfileHtmlRenderer.RenderErrorPage(title, response.Message);
            return new ContentResult
            {
                Content = errorHtml,
                ContentType = "text/html; charset=utf-8",
                StatusCode = response.StatusCode
            };
        }

        var html = PublicPetProfileHtmlRenderer.RenderProfilePage(response.Data);
        return Content(html, "text/html; charset=utf-8");
    }

    private string? ResolveClientIp()
    {
        var forwarded = Request.Headers["X-Forwarded-For"].FirstOrDefault();
        if (!string.IsNullOrWhiteSpace(forwarded))
        {
            return forwarded.Split(',')[0].Trim();
        }

        return HttpContext.Connection.RemoteIpAddress?.ToString();
    }
}
