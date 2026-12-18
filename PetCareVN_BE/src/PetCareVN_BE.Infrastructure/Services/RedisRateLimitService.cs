using Microsoft.Extensions.Caching.Distributed;
using Microsoft.Extensions.Logging;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.Infrastructure.Services;

public class RedisRateLimitService : IRateLimitService
{
    private readonly IDistributedCache _cache;
    private readonly ILogger<RedisRateLimitService> _logger;

    public RedisRateLimitService(IDistributedCache cache, ILogger<RedisRateLimitService> logger)
    {
        _cache = cache;
        _logger = logger;
    }

    public async Task<bool> IsAllowedAsync(
        string key,
        int maxRequests,
        TimeSpan window,
        CancellationToken ct = default)
    {
        if (maxRequests <= 0)
        {
            return false;
        }

        var windowSeconds = Math.Max((long)window.TotalSeconds, 1);
        var bucket = DateTimeOffset.UtcNow.ToUnixTimeSeconds() / windowSeconds;
        var bucketKey = $"{key}:{bucket}";

        try
        {
            var raw = await _cache.GetStringAsync(bucketKey, ct);
            var currentCount = int.TryParse(raw, out var parsed) ? parsed : 0;

            if (currentCount >= maxRequests)
            {
                return false;
            }

            var nextCount = currentCount + 1;
            await _cache.SetStringAsync(
                bucketKey,
                nextCount.ToString(),
                new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = window },
                ct);

            return true;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Redis rate limit check failed for key {RateLimitKey}. Allowing request.", bucketKey);
            return true;
        }
    }
}
