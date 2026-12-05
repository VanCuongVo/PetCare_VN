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
}
