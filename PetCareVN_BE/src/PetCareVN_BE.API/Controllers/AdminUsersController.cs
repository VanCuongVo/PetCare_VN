using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Controllers;

public class AdminUserDto
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string? AvatarUrl { get; set; }
    public string Role { get; set; } = "User";
    public bool IsActive { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class UpdateUserStatusRequest
{
    public bool IsActive { get; set; }
}

public class UpdateUserRoleRequest
{
    public string Role { get; set; } = "User";
}

[Authorize(Roles = nameof(UserRole.Admin))]
[Route("api/admin/users")]
public class AdminUsersController : BaseApiController
{
    private readonly IUnitOfWork _unitOfWork;

    public AdminUsersController(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    [HttpGet]
    public async Task<IActionResult> GetUsers(
        [FromQuery] string? keyword,
        [FromQuery] string? role,
        [FromQuery] bool? isActive,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        CancellationToken ct = default)
    {
        page = Math.Max(1, page);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var all = await _unitOfWork.Users.GetAllAsync(ct);
        IEnumerable<User> query = all.Where(u => u.Role == UserRole.User);

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var q = keyword.Trim().ToLowerInvariant();
            query = query.Where(u =>
                (u.FullName ?? string.Empty).ToLowerInvariant().Contains(q) ||
                (u.Email ?? string.Empty).ToLowerInvariant().Contains(q) ||
                (u.PhoneNumber ?? string.Empty).ToLowerInvariant().Contains(q));
        }

        if (!string.IsNullOrWhiteSpace(role) && Enum.TryParse<UserRole>(role.Trim(), true, out var parsedRole))
        {
            query = query.Where(u => u.Role == parsedRole);
        }

        if (isActive.HasValue)
        {
            query = query.Where(u => u.IsActive == isActive.Value);
        }

        var ordered = query.OrderByDescending(u => u.CreatedAt).ToList();
        var total = ordered.Count;
        var items = ordered
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(Map)
            .ToList();

        var paged = new PagedResponse<AdminUserDto>
        {
            Items = items,
            Page = page,
            PageSize = pageSize,
            TotalCount = total
        };
        return FromApiResponse(ApiResponse<PagedResponse<AdminUserDto>>.Ok(paged, "Lấy danh sách tài khoản thành công."));
    }

    [HttpPatch("{id:guid}/status")]
    public async Task<IActionResult> UpdateStatus(
        Guid id,
        [FromBody] UpdateUserStatusRequest request,
        CancellationToken ct = default)
    {
        var currentAdminId = User.GetUserId();
        if (id == currentAdminId && !request.IsActive)
        {
            return FromApiResponse(ApiResponse.Fail(
                "Không thể tự khóa tài khoản quản trị viên đang đăng nhập.",
                400,
                ApiErrorCodeHelper.ValidationError));
        }

        var user = await _unitOfWork.Users.GetByIdAsync(id, ct);
        if (user is null)
        {
            return FromApiResponse(ApiResponse.Fail("Không tìm thấy người dùng.", 404, ApiErrorCodeHelper.NotFound));
        }

        user.IsActive = request.IsActive;
        user.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.Users.Update(user);
        await _unitOfWork.SaveChangesAsync(ct);

        return FromApiResponse(ApiResponse<AdminUserDto>.Ok(
            Map(user),
            user.IsActive ? "Đã mở khóa tài khoản." : "Đã khóa tài khoản."));
    }

    [HttpPatch("{id:guid}/role")]
    public async Task<IActionResult> UpdateRole(
        Guid id,
        [FromBody] UpdateUserRoleRequest request,
        CancellationToken ct = default)
    {
        if (!Enum.TryParse<UserRole>(request.Role?.Trim(), true, out var newRole))
        {
            return FromApiResponse(ApiResponse.Fail(
                "Vai trò không hợp lệ (chỉ chấp nhận User hoặc Admin).",
                400,
                ApiErrorCodeHelper.ValidationError));
        }

        var currentAdminId = User.GetUserId();
        if (id == currentAdminId && newRole != UserRole.Admin)
        {
            return FromApiResponse(ApiResponse.Fail(
                "Không thể tự hạ quyền quản trị viên đang đăng nhập.",
                400,
                ApiErrorCodeHelper.ValidationError));
        }

        var user = await _unitOfWork.Users.GetByIdAsync(id, ct);
        if (user is null)
        {
            return FromApiResponse(ApiResponse.Fail("Không tìm thấy người dùng.", 404, ApiErrorCodeHelper.NotFound));
        }

        user.Role = newRole;
        user.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.Users.Update(user);
        await _unitOfWork.SaveChangesAsync(ct);

        return FromApiResponse(ApiResponse<AdminUserDto>.Ok(
            Map(user),
            $"Đã cập nhật vai trò thành {newRole}."));
    }

    private static AdminUserDto Map(User u) => new()
    {
        Id = u.Id,
        FullName = u.FullName,
        Email = u.Email,
        PhoneNumber = u.PhoneNumber,
        AvatarUrl = u.AvatarUrl,
        Role = u.Role.ToString(),
        IsActive = u.IsActive,
        LastLoginAt = u.LastLoginAt,
        CreatedAt = u.CreatedAt
    };
}
