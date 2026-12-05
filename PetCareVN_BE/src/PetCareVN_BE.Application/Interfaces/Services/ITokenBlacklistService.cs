namespace PetCareVN_BE.Application.Interfaces.Services;

public interface ITokenBlacklistService
{
    Task BlacklistAccessTokenAsync(string jti, DateTime expiresAtUtc, CancellationToken ct = default);
    Task BlacklistRefreshTokenAsync(string tokenHash, DateTime expiresAtUtc, CancellationToken ct = default);
    Task BlacklistAllUserTokensAsync(Guid userId, CancellationToken ct = default);
    Task<bool> IsAccessTokenBlacklistedAsync(string? jti, Guid userId, long? issuedAtMs, CancellationToken ct = default);
    Task<bool> IsRefreshTokenBlacklistedAsync(string tokenHash, CancellationToken ct = default);
}
