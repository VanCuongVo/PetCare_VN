using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IJwtTokenService
{
    (string Token, DateTime ExpiresAt) GenerateAccessToken(User user);
    (string RawToken, string TokenHash, DateTime ExpiresAt) GenerateRefreshToken();
    string HashToken(string rawToken);
}

public interface IPasswordHasherService
{
    string HashPassword(User user, string password);
    bool VerifyPassword(User user, string password, string passwordHash);
}

public interface IEmailService
{
    Task SendPasswordResetOtpAsync(string toEmail, string fullName, string otp, int expiryMinutes, CancellationToken ct = default);
}
