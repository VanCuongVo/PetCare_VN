using PetCareVN_BE.Application.DTOs.Auth.Responses;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface ITokenSessionService
{
    Task<AuthResponse> IssueTokensAsync(User user, string? deviceInfo, CancellationToken ct = default);
    Task<AuthResponse> RotateRefreshTokenAsync(RefreshToken existingToken, string? deviceInfo, CancellationToken ct = default);
    Task RevokeTokenAsync(RefreshToken token, CancellationToken ct = default);
    Task RevokeAllActiveTokensAsync(Guid userId, CancellationToken ct = default);
    Task BlacklistAccessTokenAsync(string? jti, DateTime? expiresAtUtc, CancellationToken ct = default);
}
