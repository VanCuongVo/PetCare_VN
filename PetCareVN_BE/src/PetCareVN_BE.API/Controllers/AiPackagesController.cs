using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.DTOs.AiPackages;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

[Authorize]
[Route("api/ai-packages")]
public class AiPackagesController : BaseApiController
{
    private readonly IAiPackageService _service;

    public AiPackagesController(IAiPackageService service)
    {
        _service = service;
    }

    [AllowAnonymous]
    [HttpGet]
    public async Task<IActionResult> GetActive(CancellationToken ct = default)
        => FromApiResponse(await _service.GetActivePackagesAsync(ct));

    [HttpPost("orders")]
    public async Task<IActionResult> CreateOrder([FromBody] CreateAiOrderRequest request, CancellationToken ct = default)
        => FromApiResponse(await _service.CreateOrderAsync(User.GetUserId(), request, ct));

    [HttpGet("orders/me")]
    public async Task<IActionResult> GetMyOrders(CancellationToken ct = default)
        => FromApiResponse(await _service.GetMyOrdersAsync(User.GetUserId(), ct));
}

[Authorize(Roles = nameof(UserRole.Admin))]
public class AdminAiPackagesController : BaseApiController
{
    private readonly IAiPackageService _service;

    public AdminAiPackagesController(IAiPackageService service)
    {
        _service = service;
    }

    [HttpGet("/api/admin/ai-packages")]
    public async Task<IActionResult> GetAll(CancellationToken ct = default)
        => FromApiResponse(await _service.AdminGetAllPackagesAsync(ct));

    [HttpPost("/api/admin/ai-packages")]
    public async Task<IActionResult> Create([FromBody] UpsertAiPackageRequest request, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminCreatePackageAsync(request, ct));

    [HttpPut("/api/admin/ai-packages/{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpsertAiPackageRequest request, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminUpdatePackageAsync(id, request, ct));

    [HttpPatch("/api/admin/ai-packages/{id:guid}/toggle-active")]
    public async Task<IActionResult> ToggleActive(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminTogglePackageActiveAsync(id, ct));

    [HttpDelete("/api/admin/ai-packages/{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminDeletePackageAsync(id, ct));

    [HttpGet("/api/admin/ai-orders")]
    public async Task<IActionResult> GetOrders([FromQuery] string? status, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminGetOrdersAsync(status, ct));

    [HttpPatch("/api/admin/ai-orders/{id:guid}/approve")]
    public async Task<IActionResult> ApproveOrder(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminApproveOrderAsync(id, ct));

    [HttpPatch("/api/admin/ai-orders/{id:guid}/cancel")]
    public async Task<IActionResult> CancelOrder(Guid id, CancellationToken ct = default)
        => FromApiResponse(await _service.AdminCancelOrderAsync(id, ct));
}
