using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.API.Extensions;

public static class ClaimsPrincipalExtensions
{
    public static Guid GetUserId(this ClaimsPrincipal principal)
    {
        var userIdValue = principal.FindFirstValue(ClaimTypes.NameIdentifier)
                          ?? principal.FindFirstValue(JwtRegisteredClaimNames.Sub);

        if (string.IsNullOrWhiteSpace(userIdValue) || !Guid.TryParse(userIdValue, out var userId))
        {
            throw new UnauthorizedException(ApiMessageHelper.Auth.InvalidToken);
        }

        return userId;
    }

    public static string? GetTokenJti(this ClaimsPrincipal principal)
    {
        return principal.FindFirstValue(JwtRegisteredClaimNames.Jti);
    }

    public static DateTime? GetTokenExpiresAtUtc(this ClaimsPrincipal principal)
    {
        var expValue = principal.FindFirstValue(JwtRegisteredClaimNames.Exp);
        if (long.TryParse(expValue, out var expSeconds))
        {
            return DateTimeOffset.FromUnixTimeSeconds(expSeconds).UtcDateTime;
        }

        return null;
    }
}
