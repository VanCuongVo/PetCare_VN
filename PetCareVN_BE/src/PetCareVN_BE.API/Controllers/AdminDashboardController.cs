using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

public class DashboardRecentOrderDto
{
    public string OrderCode { get; set; } = string.Empty;
    public string UserEmail { get; set; } = string.Empty;
    public string PackageName { get; set; } = string.Empty;
    public decimal AmountVnd { get; set; }
    public string Status { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class DashboardRecentUserDto
{
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Role { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class AdminDashboardSummaryDto
{
    public int TotalUsers { get; set; }
    public int ActiveUsers { get; set; }
    public int TotalPets { get; set; }
    public int TotalMedicalRecords { get; set; }
    public int CompletedMedicalRecords { get; set; }
    public int TotalSpecies { get; set; }
    public int TotalBreeds { get; set; }
    public int TotalRecordTypes { get; set; }
    public int TotalToxicityItems { get; set; }
    public int TotalTriageScans { get; set; }
    public int TriageGreenCount { get; set; }
    public int TriageYellowCount { get; set; }
    public int TriageRedCount { get; set; }
    public int TotalAiOrders { get; set; }
    public int PaidAiOrders { get; set; }
    public int PendingAiOrders { get; set; }
    public decimal TotalRevenueVnd { get; set; }
    public List<DashboardRecentOrderDto> RecentOrders { get; set; } = new();
    public List<DashboardRecentUserDto> RecentUsers { get; set; } = new();
}

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/dashboard")]
public class AdminDashboardController : BaseApiController
{
    private readonly IUnitOfWork _unitOfWork;

    public AdminDashboardController(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary(CancellationToken ct = default)
    {
        var users = await _unitOfWork.Users.GetAllAsync(ct);
        var pets = await _unitOfWork.Pets.GetAllAsync(ct);
        var records = await _unitOfWork.MedicalRecords.GetAllAsync(ct);
        var species = await _unitOfWork.PetSpecies.GetAllAsync(ct);
        var breeds = await _unitOfWork.PetBreeds.GetAllAsync(ct);
        var recordTypes = await _unitOfWork.MedicalRecordTypes.GetAllAsync(ct);
        var toxicity = await _unitOfWork.ToxicityItems.GetAllAsync(ct);
        var triages = await _unitOfWork.SymptomTriageRecords.GetAllAsync(ct);
        var orders = await _unitOfWork.AiPackageOrders.GetAllAsync(ct);
        var packages = (await _unitOfWork.AiPackages.GetAllAsync(ct)).ToDictionary(p => p.Id);
        var userMap = users.ToDictionary(u => u.Id);

        var activeRecords = records.Where(r => r.Status == RecordStatus.Active).ToList();
        var paidOrders = orders.Where(o => o.Status == "PAID").ToList();
        var customerUsers = users.Where(u => u.Role == UserRole.User).ToList();

        var dto = new AdminDashboardSummaryDto
        {
            TotalUsers = customerUsers.Count,
            ActiveUsers = customerUsers.Count(u => u.IsActive),
            TotalPets = pets.Count,
            TotalMedicalRecords = activeRecords.Count,
            CompletedMedicalRecords = activeRecords.Count(r => r.IsCompleted),
            TotalSpecies = species.Count,
            TotalBreeds = breeds.Count,
            TotalRecordTypes = recordTypes.Count,
            TotalToxicityItems = toxicity.Count(t => t.IsActive),
            TotalTriageScans = triages.Count,
            TriageGreenCount = triages.Count(t => t.RiskLevel == "GREEN"),
            TriageYellowCount = triages.Count(t => t.RiskLevel == "YELLOW"),
            TriageRedCount = triages.Count(t => t.RiskLevel == "RED"),
            TotalAiOrders = orders.Count,
            PaidAiOrders = paidOrders.Count,
            PendingAiOrders = orders.Count(o => o.Status == "PENDING"),
            TotalRevenueVnd = paidOrders.Sum(o => o.AmountVnd),
            RecentOrders = orders
                .OrderByDescending(o => o.CreatedAt)
                .Take(5)
                .Select(o => new DashboardRecentOrderDto
                {
                    OrderCode = o.OrderCode,
                    UserEmail = userMap.GetValueOrDefault(o.UserId)?.Email ?? "",
                    PackageName = packages.GetValueOrDefault(o.PackageId)?.Name ?? "Gói AI",
                    AmountVnd = o.AmountVnd,
                    Status = o.Status,
                    CreatedAt = o.CreatedAt
                })
                .ToList(),
            RecentUsers = customerUsers
                .OrderByDescending(u => u.CreatedAt)
                .Take(5)
                .Select(u => new DashboardRecentUserDto
                {
                    FullName = u.FullName,
                    Email = u.Email,
                    Role = u.Role.ToString(),
                    IsActive = u.IsActive,
                    CreatedAt = u.CreatedAt
                })
                .ToList()
        };

        return FromApiResponse(ApiResponse<AdminDashboardSummaryDto>.Ok(dto, "Lấy thống kê tổng quan thành công."));
    }
}
