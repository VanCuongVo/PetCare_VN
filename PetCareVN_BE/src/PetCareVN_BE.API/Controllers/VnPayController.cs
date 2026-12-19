using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.AiPackages;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Infrastructure.ExternalServices;

namespace PetCareVN_BE.API.Controllers;

public class VnPayCreateUrlRequest
{
    public Guid PackageId { get; set; }
}

public class VnPayCreateUrlResponse
{
    public string OrderCode { get; set; } = string.Empty;
    public decimal AmountVnd { get; set; }
    public string PaymentUrl { get; set; } = string.Empty;
}

[Route("api/payments/vnpay")]
public class VnPayController : BaseApiController
{
    private readonly IVnPayService _vnPayService;
    private readonly IAiPackageService _aiPackageService;
    private readonly IUnitOfWork _unitOfWork;

    public VnPayController(
        IVnPayService vnPayService,
        IAiPackageService aiPackageService,
        IUnitOfWork unitOfWork)
    {
        _vnPayService = vnPayService;
        _aiPackageService = aiPackageService;
        _unitOfWork = unitOfWork;
    }

    [Authorize]
    [HttpPost("create-url")]
    public async Task<IActionResult> CreateUrl(
        [FromBody] VnPayCreateUrlRequest request,
        CancellationToken ct = default)
    {
        if (!_vnPayService.IsConfigured)
        {
            return FromApiResponse(ApiResponse<VnPayCreateUrlResponse>.Fail(
                "VNPay Sandbox chưa được cấu hình TmnCode / HashSecret trên Backend (appsettings).",
                503,
                "VNPAY_NOT_CONFIGURED"));
        }

        var orderRes = await _aiPackageService.CreateOrderAsync(
            User.GetUserId(),
            new CreateAiOrderRequest { PackageId = request.PackageId, PaymentMethod = "VNPAY" },
            ct);

        if (!orderRes.Success || orderRes.Data is null)
            return FromApiResponse(orderRes);

        var orderEntity = await _unitOfWork.AiPackageOrders.GetByIdAsync(orderRes.Data.Id, ct);
        if (orderEntity is null)
            return FromApiResponse(ApiResponse<VnPayCreateUrlResponse>.Fail("Không tìm thấy đơn hàng vừa tạo.", 500));

        var ip = HttpContext.Connection.RemoteIpAddress?.MapToIPv4().ToString() ?? "127.0.0.1";
        var orderInfo = $"Thanh toan goi AI PetCareVN {orderEntity.OrderCode}";
        var paymentUrl = _vnPayService.CreatePaymentUrl(orderEntity, ip, orderInfo);

        return FromApiResponse(ApiResponse<VnPayCreateUrlResponse>.Ok(
            new VnPayCreateUrlResponse
            {
                OrderCode = orderEntity.OrderCode,
                AmountVnd = orderEntity.AmountVnd,
                PaymentUrl = paymentUrl
            },
            "Tạo link thanh toán VNPay thành công."));
    }

    [AllowAnonymous]
    [HttpGet("return")]
    public async Task<IActionResult> Return(CancellationToken ct = default)
    {
        var query = Request.Query.ToDictionary(k => k.Key, v => v.Value.ToString(), StringComparer.Ordinal);
        if (!_vnPayService.IsConfigured || !_vnPayService.VerifySignature(query))
        {
            return Content(BuildResultHtml(false, "Chữ ký giao dịch không hợp lệ hoặc VNPay chưa được cấu hình.", ""), "text/html; charset=utf-8");
        }

        var orderCode = query.GetValueOrDefault("vnp_TxnRef", "");
        var responseCode = query.GetValueOrDefault("vnp_ResponseCode", "");
        var txnStatus = query.GetValueOrDefault("vnp_TransactionStatus", "");

        var order = await _unitOfWork.AiPackageOrders.FirstOrDefaultAsync(x => x.OrderCode == orderCode, ct);
        if (order is null)
            return Content(BuildResultHtml(false, $"Không tìm thấy đơn hàng {orderCode}.", orderCode), "text/html; charset=utf-8");

        if (responseCode == "00" && txnStatus == "00")
        {
            // Idempotent: marks PAID and credits wallet/subscription once
            await _aiPackageService.AdminApproveOrderAsync(order.Id, ct);
            return Content(BuildResultHtml(true, "Thanh toán VNPay thành công! Lượt AI đã được cộng vào tài khoản của bạn. Bạn có thể quay lại ứng dụng PetCare VN.", orderCode), "text/html; charset=utf-8");
        }

        return Content(BuildResultHtml(false, $"Thanh toán chưa hoàn tất (mã lỗi VNPay: {responseCode}).", orderCode), "text/html; charset=utf-8");
    }

    [AllowAnonymous]
    [HttpGet("ipn")]
    public async Task<IActionResult> Ipn(CancellationToken ct = default)
    {
        var query = Request.Query.ToDictionary(k => k.Key, v => v.Value.ToString(), StringComparer.Ordinal);
        if (!_vnPayService.IsConfigured || !_vnPayService.VerifySignature(query))
            return Ok(new { RspCode = "97", Message = "Invalid signature" });

        var orderCode = query.GetValueOrDefault("vnp_TxnRef", "");
        var responseCode = query.GetValueOrDefault("vnp_ResponseCode", "");
        var txnStatus = query.GetValueOrDefault("vnp_TransactionStatus", "");

        var order = await _unitOfWork.AiPackageOrders.FirstOrDefaultAsync(x => x.OrderCode == orderCode, ct);
        if (order is null)
            return Ok(new { RspCode = "01", Message = "Order not found" });

        if (order.Status == "PAID")
            return Ok(new { RspCode = "02", Message = "Order already confirmed" });

        if (responseCode == "00" && txnStatus == "00")
        {
            await _aiPackageService.AdminApproveOrderAsync(order.Id, ct);
            return Ok(new { RspCode = "00", Message = "Confirm Success" });
        }

        return Ok(new { RspCode = "00", Message = "Transaction failed recorded" });
    }

    private static string BuildResultHtml(bool success, string message, string orderCode)
    {
        var color = success ? "#0D9488" : "#DC2626";
        var title = success ? "Thanh toán thành công" : "Thanh toán thất bại";
        return $$"""
            <!doctype html>
            <html lang="vi">
            <head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{{title}} - PetCare VN</title></head>
            <body style="font-family:system-ui,sans-serif;background:#f8fafc;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;padding:20px;">
              <div style="background:#fff;border-radius:16px;padding:28px;max-width:420px;width:100%;text-align:center;box-shadow:0 8px 30px rgba(0,0,0,0.08);">
                <h2 style="color:{{color}};margin:0 0 10px;">{{title}}</h2>
                <p style="color:#334155;line-height:1.5;">{{message}}</p>
                <p style="font-size:13px;color:#64748b;">Mã đơn: <strong>{{orderCode}}</strong></p>
              </div>
            </body>
            </html>
            """;
    }
}
