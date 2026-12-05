using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Auth.Requests;
using PetCareVN_BE.Application.DTOs.Auth.Responses;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IAuthService
{
    Task<ApiResponse<AuthResponse>> RegisterAsync(RegisterRequest request, CancellationToken ct = default);
    Task<ApiResponse<AuthResponse>> LoginAsync(LoginRequest request, CancellationToken ct = default);
    Task<ApiResponse<AuthResponse>> RefreshTokenAsync(RefreshTokenRequest request, CancellationToken ct = default);
    Task<ApiResponse> LogoutAsync(
        Guid userId,
        LogoutRequest? request,
        string? accessTokenJti = null,
        DateTime? accessTokenExpiresAtUtc = null,
        CancellationToken ct = default);
    Task<ApiResponse> ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken ct = default);
    Task<ApiResponse> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken ct = default);
    Task<ApiResponse> VerifyResetOtpAsync(VerifyOtpRequest request, CancellationToken ct = default);
    Task<ApiResponse> ResetPasswordAsync(ResetPasswordRequest request, CancellationToken ct = default);
    Task<ApiResponse<UserProfileResponse>> GetProfileAsync(Guid userId, CancellationToken ct = default);
}
