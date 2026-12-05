using System.Net;
using System.Net.Mail;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class SmtpEmailService : IEmailService
{
    private readonly EmailSettings _settings;
    private readonly ILogger<SmtpEmailService> _logger;

    public SmtpEmailService(IOptions<EmailSettings> options, ILogger<SmtpEmailService> logger)
    {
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
        var isSmtpConfigured = !string.IsNullOrWhiteSpace(_settings.SmtpHost)
                               && !string.IsNullOrWhiteSpace(_settings.Username)
                               && !string.IsNullOrWhiteSpace(_settings.Password);

        if (!isSmtpConfigured)
        {
            _logger.LogWarning(
                "[DEV EMAIL FALLBACK] SMTP chưa được cấu hình. OTP đặt lại mật khẩu cho {Email}: {Otp} (hết hạn sau {Minutes} phút)",
                toEmail, otp, expiryMinutes);
            return;
        }

        var fromAddress = string.IsNullOrWhiteSpace(_settings.FromEmail)
            ? _settings.Username
            : _settings.FromEmail;

        using var message = new MailMessage
        {
            From = new MailAddress(fromAddress, _settings.FromName),
            Subject = "[PetCareVN] Mã OTP đặt lại mật khẩu",
            IsBodyHtml = true,
            Body = $"""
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
                """
        };

        message.To.Add(toEmail);

        using var client = new SmtpClient(_settings.SmtpHost, _settings.SmtpPort)
        {
            EnableSsl = _settings.EnableSsl,
            Credentials = new NetworkCredential(_settings.Username, _settings.Password)
        };

        await client.SendMailAsync(message, ct);
        _logger.LogInformation("Đã gửi email OTP đặt lại mật khẩu tới {Email}", toEmail);
    }
}
