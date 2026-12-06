using System.Net;
using System.Net.Http.Json;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class BrevoEmailService : IEmailService
{
    private readonly HttpClient _httpClient;
    private readonly BrevoSettings _settings;
    private readonly ILogger<BrevoEmailService> _logger;

    public BrevoEmailService(
        HttpClient httpClient,
        IOptions<BrevoSettings> options,
        ILogger<BrevoEmailService> logger)
    {
        _httpClient = httpClient;
        _settings = options.Value;
        _logger = logger;
    }

    public async Task SendPasswordResetOtpAsync(
        string toEmail,
        string fullName,
        string otp,
        int expiryMinutes,
        CancellationToken ct = default)
    {
        if (!_settings.Enabled)
        {
            _logger.LogWarning(
                "[DEV EMAIL FALLBACK] Brevo đang tắt (Enabled=false). OTP đặt lại mật khẩu cho {Email}: {Otp} (hết hạn sau {Minutes} phút)",
                toEmail, otp, expiryMinutes);
            return;
        }

        var isConfigured = !string.IsNullOrWhiteSpace(_settings.ApiKey)
                           && !string.IsNullOrWhiteSpace(_settings.SenderEmail);

        if (!isConfigured)
        {
            _logger.LogWarning(
                "[DEV EMAIL FALLBACK] Brevo chưa được cấu hình đủ ApiKey/SenderEmail. OTP đặt lại mật khẩu cho {Email}: {Otp} (hết hạn sau {Minutes} phút)",
                toEmail, otp, expiryMinutes);
            return;
        }

        var htmlContent = $"""
            <div style="font-family: Arial, sans-serif; line-height: 1.6; color: #333;">
                <h2>Xin chào {WebUtility.HtmlEncode(fullName)},</h2>
                <p>Bạn đã yêu cầu đặt lại mật khẩu cho tài khoản <strong>PetCareVN</strong>.</p>
                <p>Mã OTP xác thực của bạn là:</p>
                <div style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #2b7a78; margin: 16px 0;">
                    {otp}
                </div>
                <p>Mã OTP này có hiệu lực trong <strong>{expiryMinutes} phút</strong>. Tuyệt đối không chia sẻ mã này cho bất kỳ ai.</p>
                <p>Nếu bạn không yêu cầu đặt lại mật khẩu, vui lòng bỏ qua email này.</p>
            </div>
            """;

        var payload = new
        {
            sender = new
            {
                email = _settings.SenderEmail,
                name = string.IsNullOrWhiteSpace(_settings.SenderName) ? "PetCareVN" : _settings.SenderName
            },
            to = new[]
            {
                new
                {
                    email = toEmail,
                    name = string.IsNullOrWhiteSpace(fullName) ? toEmail : fullName
                }
            },
            subject = "[PetCareVN] Mã OTP đặt lại mật khẩu",
            htmlContent
        };

        using var request = new HttpRequestMessage(HttpMethod.Post, "v3/smtp/email")
        {
            Content = JsonContent.Create(payload)
        };
        request.Headers.Add("api-key", _settings.ApiKey);
        request.Headers.Add("accept", "application/json");

        using var response = await _httpClient.SendAsync(request, ct);
        if (!response.IsSuccessStatusCode)
        {
            var errorBody = await response.Content.ReadAsStringAsync(ct);
            _logger.LogError(
                "Gửi email OTP qua Brevo thất bại ({StatusCode}) tới {Email}. Response: {ErrorBody}",
                (int)response.StatusCode, toEmail, errorBody);
            throw new InvalidOperationException($"Brevo gửi email thất bại với mã {(int)response.StatusCode}.");
        }

        _logger.LogInformation("Đã gửi email OTP đặt lại mật khẩu qua Brevo tới {Email}", toEmail);
    }
}
