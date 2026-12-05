using PetCareVN_BE.Application.DTOs.Auth.Responses;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Common.Mappings;

public static class AuthMapping
{
    public static UserProfileResponse ToUserProfileResponse(this User user) =>
        new()
        {
            Id = user.Id,
            FullName = user.FullName,
            Email = user.Email,
            PhoneNumber = user.PhoneNumber,
            AvatarUrl = user.AvatarUrl,
            Role = user.Role.ToString(),
            IsActive = user.IsActive,
            CreatedAt = user.CreatedAt,
            LastLoginAt = user.LastLoginAt
        };

    public static AuthResponse ToAuthResponse(
        this User user,
        string accessToken,
        string refreshToken,
        DateTime accessTokenExpiresAt,
        DateTime refreshTokenExpiresAt) =>
        new()
        {
            AccessToken = accessToken,
            RefreshToken = refreshToken,
            AccessTokenExpiresAt = accessTokenExpiresAt,
            RefreshTokenExpiresAt = refreshTokenExpiresAt,
            User = user.ToUserProfileResponse()
        };
}
