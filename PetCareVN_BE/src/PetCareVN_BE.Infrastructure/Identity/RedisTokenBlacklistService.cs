using Microsoft.Extensions.Caching.Distributed;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.Infrastructure.Identity;

public class RedisTokenBlacklistService : ITokenBlacklistService
{
    private const string AccessTokenKeyPrefix = "auth:blacklist:jti:";
    private const string RefreshTokenKeyPrefix = "auth:blacklist:refresh:";
    private const string UserRevokeKeyPrefix = "auth:blacklist:user:";

    private readonly IDistributedCache _cache;
    private readonly JwtSettings _jwtSettings;

    public RedisTokenBlacklistService(IDistributedCache cache, IOptions<JwtSettings> jwtOptions)
    {
        _cache = cache;
        _jwtSettings = jwtOptions.Value;
    }

    public async Task BlacklistAccessTokenAsync(string jti, DateTime expiresAtUtc, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(jti))
        {
            return;
        }

        var ttl = expiresAtUtc - DateTime.UtcNow;
        if (ttl <= TimeSpan.Zero)
        {
            return;
        }

        await _cache.SetStringAsync(
            $"{AccessTokenKeyPrefix}{jti}",
            "revoked",
            new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = ttl },
            ct);
    }  

    public async Task BlacklistRefreshTokenAsync(string tokenHash, DateTime expiresAtUtc, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(tokenHash))
        {
            return;
        }

        var ttl = expiresAtUtc - DateTime.UtcNow;
        if (ttl <= TimeSpan.Zero)
        {
            return;
        }

        await _cache.SetStringAsync(
            $"{RefreshTokenKeyPrefix}{tokenHash}",
            "revoked",
            new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = ttl },
            ct);
    }

    public async Task BlacklistAllUserTokensAsync(Guid userId, CancellationToken ct = default)
    {
        var revokedAtMs = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds().ToString();
        var ttl = TimeSpan.FromMinutes(Math.Max(_jwtSettings.AccessTokenExpirationMinutes, 1));

        await _cache.SetStringAsync(
            $"{UserRevokeKeyPrefix}{userId}",
            revokedAtMs,
            new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = ttl },
            ct);
    }

    public async Task<bool> IsAccessTokenBlacklistedAsync(
        string? jti,
        Guid userId,
        long? issuedAtMs,
        CancellationToken ct = default)
    {
        if (!string.IsNullOrWhiteSpace(jti))
        {
            var revokedJti = await _cache.GetStringAsync($"{AccessTokenKeyPrefix}{jti}", ct);
            if (!string.IsNullOrEmpty(revokedJti))
            {
                return true;
            }
        }

        var userRevokedValue = await _cache.GetStringAsync($"{UserRevokeKeyPrefix}{userId}", ct);
        if (!string.IsNullOrEmpty(userRevokedValue) && long.TryParse(userRevokedValue, out var revokedAtMs))
        {
            if (!issuedAtMs.HasValue || issuedAtMs.Value <= revokedAtMs)
            {
                return true;
            }
        }

        return false;
    }

    public async Task<bool> IsRefreshTokenBlacklistedAsync(string tokenHash, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(tokenHash))
        {
            return false;
        }

        var value = await _cache.GetStringAsync($"{RefreshTokenKeyPrefix}{tokenHash}", ct);
        return !string.IsNullOrEmpty(value);
    }
}
