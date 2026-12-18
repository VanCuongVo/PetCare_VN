namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IRateLimitService
{
    Task<bool> IsAllowedAsync(string key, int maxRequests, TimeSpan window, CancellationToken ct = default);
}
