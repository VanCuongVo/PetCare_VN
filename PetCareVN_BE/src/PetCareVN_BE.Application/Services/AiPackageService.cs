using System.Text.RegularExpressions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.AiPackages;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class AiPackageService : IAiPackageService
{
    private static readonly Regex CodePattern = new("^[A-Z0-9_]{2,60}$", RegexOptions.Compiled);
    private static readonly HashSet<string> AllowedTypes = new(StringComparer.OrdinalIgnoreCase) { "CREDIT_PACK", "SUBSCRIPTION" };
    private readonly IUnitOfWork _unitOfWork;

    public AiPackageService(IUnitOfWork unitOfWork)
    {
        _unitOfWork = unitOfWork;
    }

    public async Task<ApiResponse<List<AiPackageResponse>>> GetActivePackagesAsync(CancellationToken ct = default)
    {
        var items = await _unitOfWork.AiPackages.FindAsync(x => x.IsActive, ct);
        return ApiResponse<List<AiPackageResponse>>.Ok(
            items.OrderBy(x => x.DisplayOrder).ThenBy(x => x.PriceVnd).Select(MapPackage).ToList(),
            "Lấy danh sách gói AI thành công.");
    }

    public async Task<ApiResponse<AiPackageOrderResponse>> CreateOrderAsync(
        Guid userId,
        CreateAiOrderRequest request,
        CancellationToken ct = default)
    {
        var pkg = await _unitOfWork.AiPackages.GetByIdAsync(request.PackageId, ct);
        if (pkg is null || !pkg.IsActive)
            return ApiResponse<AiPackageOrderResponse>.Fail("Gói dịch vụ không tồn tại hoặc đã ngừng bán.", 404, ApiErrorCodeHelper.NotFound);

        var user = await _unitOfWork.Users.GetByIdAsync(userId, ct);
        var vnNow = DateTime.UtcNow.AddHours(7);
        var suffix = Random.Shared.Next(1000, 9999);
        var orderCode = $"PCV-{vnNow:yyyyMMdd}-{suffix}";

        var order = new AiPackageOrder
        {
            OrderCode = orderCode,
            UserId = userId,
            PackageId = pkg.Id,
            AmountVnd = pkg.PriceVnd,
            PaymentMethod = string.IsNullOrWhiteSpace(request.PaymentMethod) ? "VIETQR" : request.PaymentMethod.Trim().ToUpperInvariant(),
            Status = "PENDING",
            ExpiresAt = DateTime.UtcNow.AddHours(24),
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.AiPackageOrders.AddAsync(order, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AiPackageOrderResponse>.Created(
            MapOrder(order, pkg, user?.Email ?? string.Empty),
            "Tạo đơn hàng thành công. Vui lòng chuyển khoản theo mã đơn để được kích hoạt.");
    }

    public async Task<ApiResponse<List<AiPackageOrderResponse>>> GetMyOrdersAsync(Guid userId, CancellationToken ct = default)
    {
        var orders = await _unitOfWork.AiPackageOrders.FindAsync(x => x.UserId == userId, ct);
        var pkgs = (await _unitOfWork.AiPackages.GetAllAsync(ct)).ToDictionary(x => x.Id);
        var user = await _unitOfWork.Users.GetByIdAsync(userId, ct);

        var result = orders
            .OrderByDescending(x => x.CreatedAt)
            .Take(30)
            .Select(o => MapOrder(o, pkgs.GetValueOrDefault(o.PackageId), user?.Email ?? string.Empty))
            .ToList();

        return ApiResponse<List<AiPackageOrderResponse>>.Ok(result, "Lấy lịch sử đơn hàng thành công.");
    }

    public async Task<ApiResponse<List<AiPackageResponse>>> AdminGetAllPackagesAsync(CancellationToken ct = default)
    {
        var items = await _unitOfWork.AiPackages.GetAllAsync(ct);
        return ApiResponse<List<AiPackageResponse>>.Ok(
            items.OrderBy(x => x.DisplayOrder).ThenBy(x => x.PriceVnd).Select(MapPackage).ToList(),
            "Lấy danh sách gói AI thành công.");
    }

    public async Task<ApiResponse<AiPackageResponse>> AdminCreatePackageAsync(UpsertAiPackageRequest request, CancellationToken ct = default)
    {
        var error = ValidatePackage(request, out var code, out var pkgType);
        if (error is not null)
            return ApiResponse<AiPackageResponse>.Fail(error, 400, ApiErrorCodeHelper.ValidationError);

        if (await _unitOfWork.AiPackages.AnyAsync(x => x.Code == code, ct))
            return ApiResponse<AiPackageResponse>.Fail($"Mã gói \"{code}\" đã tồn tại.", 409, ApiErrorCodeHelper.Conflict);

        var entity = new AiPackage
        {
            Code = code,
            Name = request.Name.Trim(),
            PackageType = pkgType,
            PriceVnd = request.PriceVnd,
            CreditsAmount = Math.Max(0, request.CreditsAmount),
            DurationDays = Math.Max(0, request.DurationDays),
            IsUnlimited = request.IsUnlimited,
            Description = StringHelper.NormalizeNullable(request.Description),
            DisplayOrder = request.DisplayOrder,
            IsActive = request.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.AiPackages.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AiPackageResponse>.Created(MapPackage(entity), "Tạo gói cước AI thành công.");
    }

    public async Task<ApiResponse<AiPackageResponse>> AdminUpdatePackageAsync(Guid id, UpsertAiPackageRequest request, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.AiPackages.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse<AiPackageResponse>.Fail("Không tìm thấy gói cước AI.", 404, ApiErrorCodeHelper.NotFound);

        var error = ValidatePackage(request, out var code, out var pkgType);
        if (error is not null)
            return ApiResponse<AiPackageResponse>.Fail(error, 400, ApiErrorCodeHelper.ValidationError);

        if (await _unitOfWork.AiPackages.AnyAsync(x => x.Code == code && x.Id != id, ct))
            return ApiResponse<AiPackageResponse>.Fail($"Mã gói \"{code}\" đã tồn tại.", 409, ApiErrorCodeHelper.Conflict);

        entity.Code = code;
        entity.Name = request.Name.Trim();
        entity.PackageType = pkgType;
        entity.PriceVnd = request.PriceVnd;
        entity.CreditsAmount = Math.Max(0, request.CreditsAmount);
        entity.DurationDays = Math.Max(0, request.DurationDays);
        entity.IsUnlimited = request.IsUnlimited;
        entity.Description = StringHelper.NormalizeNullable(request.Description);
        entity.DisplayOrder = request.DisplayOrder;
        entity.IsActive = request.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.AiPackages.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AiPackageResponse>.Ok(MapPackage(entity), "Cập nhật gói cước AI thành công.");
    }

    public async Task<ApiResponse<AiPackageResponse>> AdminTogglePackageActiveAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.AiPackages.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse<AiPackageResponse>.Fail("Không tìm thấy gói cước AI.", 404, ApiErrorCodeHelper.NotFound);

        entity.IsActive = !entity.IsActive;
        entity.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.AiPackages.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AiPackageResponse>.Ok(MapPackage(entity), entity.IsActive ? "Đã mở bán gói." : "Đã tạm ngừng bán gói.");
    }

    public async Task<ApiResponse> AdminDeletePackageAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _unitOfWork.AiPackages.GetByIdAsync(id, ct);
        if (entity is null)
            return ApiResponse.Fail("Không tìm thấy gói cước AI.", 404, ApiErrorCodeHelper.NotFound);

        var hasOrders = await _unitOfWork.AiPackageOrders.AnyAsync(x => x.PackageId == id, ct);
        if (hasOrders)
            return ApiResponse.Fail("Gói đã có đơn hàng, vui lòng tạm ngừng bán thay vì xóa.", 409, ApiErrorCodeHelper.Conflict);

        _unitOfWork.AiPackages.Delete(entity);
        await _unitOfWork.SaveChangesAsync(ct);
        return ApiResponse.Ok("Đã xóa gói cước AI.");
    }

    public async Task<ApiResponse<List<AiPackageOrderResponse>>> AdminGetOrdersAsync(string? status, CancellationToken ct = default)
    {
        var orders = string.IsNullOrWhiteSpace(status)
            ? await _unitOfWork.AiPackageOrders.GetAllAsync(ct)
            : await _unitOfWork.AiPackageOrders.FindAsync(x => x.Status == status.Trim().ToUpperInvariant(), ct);

        var pkgs = (await _unitOfWork.AiPackages.GetAllAsync(ct)).ToDictionary(x => x.Id);
        var users = (await _unitOfWork.Users.GetAllAsync(ct)).ToDictionary(x => x.Id);

        var result = orders
            .OrderByDescending(x => x.CreatedAt)
            .Select(o => MapOrder(
                o,
                pkgs.GetValueOrDefault(o.PackageId),
                users.GetValueOrDefault(o.UserId)?.Email ?? string.Empty))
            .ToList();

        return ApiResponse<List<AiPackageOrderResponse>>.Ok(result, "Lấy danh sách đơn hàng AI thành công.");
    }

    public async Task<ApiResponse<AiPackageOrderResponse>> AdminApproveOrderAsync(Guid orderId, CancellationToken ct = default)
    {
        var order = await _unitOfWork.AiPackageOrders.GetByIdAsync(orderId, ct);
        if (order is null)
            return ApiResponse<AiPackageOrderResponse>.Fail("Không tìm thấy đơn hàng.", 404, ApiErrorCodeHelper.NotFound);

        var pkg = await _unitOfWork.AiPackages.GetByIdAsync(order.PackageId, ct);
        var user = await _unitOfWork.Users.GetByIdAsync(order.UserId, ct);

        // Idempotent: approving an already PAID order returns success without double-crediting
        if (order.Status == "PAID")
        {
            return ApiResponse<AiPackageOrderResponse>.Ok(
                MapOrder(order, pkg, user?.Email ?? string.Empty),
                "Đơn hàng này đã được duyệt và cộng lượt trước đó.");
        }

        if (order.Status == "CANCELLED" || order.Status == "EXPIRED")
        {
            return ApiResponse<AiPackageOrderResponse>.Fail("Không thể duyệt đơn hàng đã hủy hoặc hết hạn.", 400, ApiErrorCodeHelper.ValidationError);
        }

        if (pkg is null)
            return ApiResponse<AiPackageOrderResponse>.Fail("Không tìm thấy gói của đơn hàng.", 404, ApiErrorCodeHelper.NotFound);

        var now = DateTime.UtcNow;
        order.Status = "PAID";
        order.PaidAt = now;
        order.UpdatedAt = now;
        _unitOfWork.AiPackageOrders.Update(order);

        if (pkg.PackageType == "CREDIT_PACK")
        {
            var wallet = await _unitOfWork.UserAiWallets.FirstOrDefaultAsync(x => x.UserId == order.UserId, ct);
            if (wallet is null)
            {
                await _unitOfWork.UserAiWallets.AddAsync(new UserAiWallet
                {
                    UserId = order.UserId,
                    BonusCredits = pkg.CreditsAmount,
                    TotalPurchasedCredits = pkg.CreditsAmount,
                    CreatedAt = now
                }, ct);
            }
            else
            {
                wallet.BonusCredits += pkg.CreditsAmount;
                wallet.TotalPurchasedCredits += pkg.CreditsAmount;
                wallet.UpdatedAt = now;
                _unitOfWork.UserAiWallets.Update(wallet);
            }
        }
        else if (pkg.PackageType == "SUBSCRIPTION")
        {
            var durationDays = pkg.DurationDays > 0 ? pkg.DurationDays : 30;
            var activeSub = await _unitOfWork.UserAiSubscriptions.FirstOrDefaultAsync(
                x => x.UserId == order.UserId && x.Status == "ACTIVE" && x.EndAt > now,
                ct);

            if (activeSub is null)
            {
                await _unitOfWork.UserAiSubscriptions.AddAsync(new UserAiSubscription
                {
                    UserId = order.UserId,
                    PackageId = pkg.Id,
                    StartAt = now,
                    EndAt = now.AddDays(durationDays),
                    MonthlyLimit = pkg.CreditsAmount,
                    UsedInPeriod = 0,
                    IsUnlimited = pkg.IsUnlimited,
                    Status = "ACTIVE",
                    CreatedAt = now
                }, ct);
            }
            else
            {
                activeSub.PackageId = pkg.Id;
                activeSub.EndAt = activeSub.EndAt.AddDays(durationDays);
                activeSub.MonthlyLimit = Math.Max(activeSub.MonthlyLimit, pkg.CreditsAmount);
                activeSub.IsUnlimited = activeSub.IsUnlimited || pkg.IsUnlimited;
                activeSub.UpdatedAt = now;
                _unitOfWork.UserAiSubscriptions.Update(activeSub);
            }
        }

        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AiPackageOrderResponse>.Ok(
            MapOrder(order, pkg, user?.Email ?? string.Empty),
            "Đã duyệt đơn hàng và cộng lượt / kích hoạt gói cho người dùng.");
    }

    public async Task<ApiResponse<AiPackageOrderResponse>> AdminCancelOrderAsync(Guid orderId, CancellationToken ct = default)
    {
        var order = await _unitOfWork.AiPackageOrders.GetByIdAsync(orderId, ct);
        if (order is null)
            return ApiResponse<AiPackageOrderResponse>.Fail("Không tìm thấy đơn hàng.", 404, ApiErrorCodeHelper.NotFound);

        if (order.Status == "PAID")
            return ApiResponse<AiPackageOrderResponse>.Fail("Không thể hủy đơn hàng đã thanh toán.", 400, ApiErrorCodeHelper.ValidationError);

        order.Status = "CANCELLED";
        order.UpdatedAt = DateTime.UtcNow;
        _unitOfWork.AiPackageOrders.Update(order);
        await _unitOfWork.SaveChangesAsync(ct);

        var pkg = await _unitOfWork.AiPackages.GetByIdAsync(order.PackageId, ct);
        var user = await _unitOfWork.Users.GetByIdAsync(order.UserId, ct);
        return ApiResponse<AiPackageOrderResponse>.Ok(MapOrder(order, pkg, user?.Email ?? string.Empty), "Đã hủy đơn hàng.");
    }

    private static string? ValidatePackage(UpsertAiPackageRequest req, out string code, out string pkgType)
    {
        code = (req.Code ?? string.Empty).Trim().ToUpperInvariant();
        pkgType = (req.PackageType ?? "CREDIT_PACK").Trim().ToUpperInvariant();

        if (!CodePattern.IsMatch(code))
            return "Mã gói chỉ gồm chữ IN HOA, số và dấu gạch dưới (_), độ dài 2–60 ký tự.";
        if (string.IsNullOrWhiteSpace(req.Name))
            return "Vui lòng nhập tên gói.";
        if (!AllowedTypes.Contains(pkgType))
            return "Loại gói phải là CREDIT_PACK hoặc SUBSCRIPTION.";
        if (req.PriceVnd < 0)
            return "Giá gói không hợp lệ.";
        return null;
    }

    private static AiPackageResponse MapPackage(AiPackage x) => new()
    {
        Id = x.Id,
        Code = x.Code,
        Name = x.Name,
        PackageType = x.PackageType,
        PriceVnd = x.PriceVnd,
        CreditsAmount = x.CreditsAmount,
        DurationDays = x.DurationDays,
        IsUnlimited = x.IsUnlimited,
        Description = x.Description,
        DisplayOrder = x.DisplayOrder,
        IsActive = x.IsActive,
        CreatedAt = x.CreatedAt,
        UpdatedAt = x.UpdatedAt
    };

    private static AiPackageOrderResponse MapOrder(AiPackageOrder o, AiPackage? pkg, string userEmail) => new()
    {
        Id = o.Id,
        OrderCode = o.OrderCode,
        UserId = o.UserId,
        UserEmail = userEmail,
        PackageId = o.PackageId,
        PackageCode = pkg?.Code ?? string.Empty,
        PackageName = pkg?.Name ?? "Gói AI",
        PackageType = pkg?.PackageType ?? string.Empty,
        AmountVnd = o.AmountVnd,
        PaymentMethod = o.PaymentMethod,
        Status = o.Status,
        TransferContent = o.OrderCode,
        PaidAt = o.PaidAt,
        ExpiresAt = o.ExpiresAt,
        CreatedAt = o.CreatedAt
    };
}
