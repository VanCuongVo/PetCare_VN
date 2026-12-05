using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.DTOs.Auth.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class TokenSessionService : ITokenSessionService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IJwtTokenService _jwtTokenService;
    private readonly ITokenBlacklistService _tokenBlacklistService;

    public TokenSessionService(
        IUnitOfWork unitOfWork,
        IJwtTokenService jwtTokenService,
        ITokenBlacklistService tokenBlacklistService)
    {
        _unitOfWork = unitOfWork;
        _jwtTokenService = jwtTokenService;
        _tokenBlacklistService = tokenBlacklistService;
    }

    public async Task<AuthResponse> IssueTokensAsync(User user, string? deviceInfo, CancellationToken ct = default)
    {
        var (accessToken, accessExpiresAt) = _jwtTokenService.GenerateAccessToken(user);
        var (rawRefresh, refreshHash, refreshExpiresAt) = _jwtTokenService.GenerateRefreshToken();

        var refreshToken = new RefreshToken
        {
            UserId = user.Id,
            TokenHash = refreshHash,
            ExpiresAt = refreshExpiresAt,
            DeviceInfo = deviceInfo,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.RefreshTokens.AddAsync(refreshToken, ct);

        return user.ToAuthResponse(accessToken, rawRefresh, accessExpiresAt, refreshExpiresAt);
    }

    public async Task<AuthResponse> RotateRefreshTokenAsync(RefreshToken existingToken, string? deviceInfo, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        var (accessToken, accessExpiresAt) = _jwtTokenService.GenerateAccessToken(existingToken.User);
        var (newRawRefresh, newRefreshHash, refreshExpiresAt) = _jwtTokenService.GenerateRefreshToken();

        existingToken.RevokedAt = now;
        existingToken.ReplacedByTokenHash = newRefreshHash;
        existingToken.UpdatedAt = now;
        _unitOfWork.RefreshTokens.Update(existingToken);

        await _tokenBlacklistService.BlacklistRefreshTokenAsync(existingToken.TokenHash, existingToken.ExpiresAt, ct);

        var newRefreshToken = new RefreshToken
        {
            UserId = existingToken.UserId,
            TokenHash = newRefreshHash,
            ExpiresAt = refreshExpiresAt,
            DeviceInfo = deviceInfo ?? existingToken.DeviceInfo,
            CreatedAt = now
        };

        await _unitOfWork.RefreshTokens.AddAsync(newRefreshToken, ct);

        return existingToken.User.ToAuthResponse(accessToken, newRawRefresh, accessExpiresAt, refreshExpiresAt);
    }

    public async Task RevokeTokenAsync(RefreshToken token, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        token.RevokedAt = now;
        token.UpdatedAt = now;
        _unitOfWork.RefreshTokens.Update(token);

        await _tokenBlacklistService.BlacklistRefreshTokenAsync(token.TokenHash, token.ExpiresAt, ct);
    }

    public async Task RevokeAllActiveTokensAsync(Guid userId, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        var activeTokens = await _unitOfWork.RefreshTokens.FindAsync(
            x => x.UserId == userId && x.RevokedAt == null && x.ExpiresAt > now,
            ct);

        foreach (var token in activeTokens)
        {
            token.RevokedAt = now;
            token.UpdatedAt = now;
            await _tokenBlacklistService.BlacklistRefreshTokenAsync(token.TokenHash, token.ExpiresAt, ct);
        }

        if (activeTokens.Count > 0)
        {
            _unitOfWork.RefreshTokens.UpdateRange(activeTokens);
        }

        await _tokenBlacklistService.BlacklistAllUserTokensAsync(userId, ct);
    }

    public async Task BlacklistAccessTokenAsync(string? jti, DateTime? expiresAtUtc, CancellationToken ct = default)
    {
        if (!string.IsNullOrWhiteSpace(jti) && expiresAtUtc.HasValue)
        {
            await _tokenBlacklistService.BlacklistAccessTokenAsync(jti, expiresAtUtc.Value, ct);
        }
    }
}
