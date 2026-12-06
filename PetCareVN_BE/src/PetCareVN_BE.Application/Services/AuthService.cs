using PetCareVN_BE.Application.Common.Interfaces;
using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Auth.Requests;
using PetCareVN_BE.Application.DTOs.Auth.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class AuthService : IAuthService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IJwtTokenService _jwtTokenService;
    private readonly IPasswordHasherService _passwordHasher;
    private readonly ITokenSessionService _tokenSessionService;
    private readonly ITokenBlacklistService _tokenBlacklistService;
    private readonly IOtpService _otpService;
    private readonly ICurrentUserService _currentUserService;
    private readonly IFirebaseAuthService _firebaseAuthService;

    public AuthService(
        IUnitOfWork unitOfWork,
        IJwtTokenService jwtTokenService,
        IPasswordHasherService passwordHasher,
        ITokenSessionService tokenSessionService,
        ITokenBlacklistService tokenBlacklistService,
        IOtpService otpService,
        ICurrentUserService currentUserService,
        IFirebaseAuthService firebaseAuthService)
    {
        _unitOfWork = unitOfWork;
        _jwtTokenService = jwtTokenService;
        _passwordHasher = passwordHasher;
        _tokenSessionService = tokenSessionService;
        _tokenBlacklistService = tokenBlacklistService;
        _otpService = otpService;
        _currentUserService = currentUserService;
        _firebaseAuthService = firebaseAuthService;
    }

    public async Task<ApiResponse<UserProfileResponse>> RegisterAsync(RegisterRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = StringHelper.NormalizeEmail(request.Email);
        var normalizedPhone = StringHelper.NormalizeNullable(request.PhoneNumber);

        if (await _unitOfWork.Users.AnyAsync(x => x.Email == normalizedEmail, ct))
        {
            return ApiResponse<UserProfileResponse>.Fail(ApiMessageHelper.Auth.EmailAlreadyExists, 409, ApiErrorCodeHelper.Conflict);
        }

        if (normalizedPhone is not null && await _unitOfWork.Users.AnyAsync(x => x.PhoneNumber == normalizedPhone, ct))
        {
            return ApiResponse<UserProfileResponse>.Fail(ApiMessageHelper.Auth.PhoneAlreadyExists, 409, ApiErrorCodeHelper.Conflict);
        }

        var user = new User
        {
            FullName = request.FullName.Trim(),
            Email = normalizedEmail,
            PhoneNumber = normalizedPhone,
            Role = UserRole.User,
            IsActive = true,
            CreatedAt = DateTime.UtcNow
        };

        user.PasswordHash = _passwordHasher.HashPassword(user, request.Password);

        await _unitOfWork.Users.AddAsync(user, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<UserProfileResponse>.Created(user.ToUserProfileResponse(), ApiMessageHelper.Auth.RegisterSuccess);
    }

    public async Task<ApiResponse<AuthResponse>> LoginAsync(LoginRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = StringHelper.NormalizeEmail(request.Email);
        var user = await _unitOfWork.Users.FirstOrDefaultAsync(x => x.Email == normalizedEmail, ct);

        if (user is null)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.InvalidCredentials, 401, ApiErrorCodeHelper.Unauthorized);
        }

        if (!user.IsActive)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.AccountDisabled, 403, ApiErrorCodeHelper.Forbidden);
        }

        if (string.IsNullOrWhiteSpace(user.PasswordHash))
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.PasswordLoginNotSupported, 400, ApiErrorCodeHelper.BadRequest);
        }

        if (!_passwordHasher.VerifyPassword(user, request.Password, user.PasswordHash))
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.InvalidCredentials, 401, ApiErrorCodeHelper.Unauthorized);
        }

        var now = DateTime.UtcNow;
        user.LastLoginAt = now;
        user.UpdatedAt = now;
        _unitOfWork.Users.Update(user);

        var authResponse = await _tokenSessionService.IssueTokensAsync(user, request.DeviceInfo, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AuthResponse>.Ok(authResponse, ApiMessageHelper.Auth.LoginSuccess);
    }

    public async Task<ApiResponse<AuthResponse>> LoginWithGoogleAsync(GoogleLoginRequest request, CancellationToken ct = default)
    {
        var firebaseUser = await _firebaseAuthService.VerifyIdTokenAsync(request.IdToken.Trim(), ct);
        if (firebaseUser is null)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.InvalidGoogleToken, 401, ApiErrorCodeHelper.Unauthorized);
        }

        if (!firebaseUser.EmailVerified)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.GoogleEmailNotVerified, 403, ApiErrorCodeHelper.Forbidden);
        }

        var normalizedEmail = StringHelper.NormalizeEmail(firebaseUser.Email);
        var user = await _unitOfWork.Users.FirstOrDefaultAsync(x => x.FirebaseUid == firebaseUser.Uid, ct)
                   ?? await _unitOfWork.Users.FirstOrDefaultAsync(x => x.Email == normalizedEmail, ct);

        var now = DateTime.UtcNow;
        var avatarUrl = TrimToMaxLength(firebaseUser.AvatarUrl, 500);

        if (user is null)
        {
            var defaultName = string.IsNullOrWhiteSpace(firebaseUser.FullName)
                ? normalizedEmail.Split('@')[0]
                : firebaseUser.FullName.Trim();

            user = new User
            {
                FullName = TrimToMaxLength(defaultName, 100) ?? "PetCareVN User",
                Email = normalizedEmail,
                FirebaseUid = firebaseUser.Uid,
                AvatarUrl = avatarUrl,
                PasswordHash = null,
                Role = UserRole.User,
                IsActive = true,
                CreatedAt = now,
                LastLoginAt = now
            };

            await _unitOfWork.Users.AddAsync(user, ct);
        }
        else
        {
            if (!user.IsActive)
            {
                return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.AccountDisabled, 403, ApiErrorCodeHelper.Forbidden);
            }

            if (string.IsNullOrWhiteSpace(user.FirebaseUid))
            {
                user.FirebaseUid = firebaseUser.Uid;
            }

            if (string.IsNullOrWhiteSpace(user.AvatarUrl) && !string.IsNullOrWhiteSpace(avatarUrl))
            {
                user.AvatarUrl = avatarUrl;
            }

            user.LastLoginAt = now;
            user.UpdatedAt = now;
            _unitOfWork.Users.Update(user);
        }

        var authResponse = await _tokenSessionService.IssueTokensAsync(user, request.DeviceInfo, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AuthResponse>.Ok(authResponse, ApiMessageHelper.Auth.LoginSuccess);
    }

    public async Task<ApiResponse<AuthResponse>> RefreshTokenAsync(RefreshTokenRequest request, CancellationToken ct = default)
    {
        var tokenHash = _jwtTokenService.HashToken(request.RefreshToken.Trim());

        if (await _tokenBlacklistService.IsRefreshTokenBlacklistedAsync(tokenHash, ct))
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.TokenRevoked, 401, ApiErrorCodeHelper.TokenRevoked);
        }

        var existingToken = await _unitOfWork.RefreshTokens.FirstOrDefaultAsync(
            x => x.TokenHash == tokenHash,
            ct,
            x => x.User);

        if (existingToken is null)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.InvalidRefreshToken, 401, ApiErrorCodeHelper.Unauthorized);
        }

        if (existingToken.IsRevoked)
        {
            await _tokenSessionService.RevokeAllActiveTokensAsync(existingToken.UserId, ct);
            await _unitOfWork.SaveChangesAsync(ct);
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.RefreshTokenRevoked, 401, ApiErrorCodeHelper.TokenRevoked);
        }

        if (existingToken.IsExpired)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.RefreshTokenExpired, 401, ApiErrorCodeHelper.Unauthorized);
        }

        if (!existingToken.User.IsActive)
        {
            return ApiResponse<AuthResponse>.Fail(ApiMessageHelper.Auth.AccountDisabled, 403, ApiErrorCodeHelper.Forbidden);
        }

        var authResponse = await _tokenSessionService.RotateRefreshTokenAsync(existingToken, request.DeviceInfo, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse<AuthResponse>.Ok(authResponse, ApiMessageHelper.Auth.RefreshTokenSuccess);
    }

    public async Task<ApiResponse> LogoutAsync(Guid userId, LogoutRequest? request, CancellationToken ct = default)
    {
        await _tokenSessionService.BlacklistAccessTokenAsync(
            _currentUserService.TokenJti,
            _currentUserService.TokenExpiresAtUtc,
            ct);

        if (request is null || request.LogoutAllDevices || string.IsNullOrWhiteSpace(request.RefreshToken))
        {
            await _tokenSessionService.RevokeAllActiveTokensAsync(userId, ct);
            await _unitOfWork.SaveChangesAsync(ct);
            return ApiResponse.Ok(ApiMessageHelper.Auth.LogoutSuccess);
        }

        var tokenHash = _jwtTokenService.HashToken(request.RefreshToken.Trim());
        var existingToken = await _unitOfWork.RefreshTokens.FirstOrDefaultAsync(x => x.TokenHash == tokenHash, ct);

        if (existingToken is not null && existingToken.UserId == userId && !existingToken.IsRevoked)
        {
            await _tokenSessionService.RevokeTokenAsync(existingToken, ct);
            await _unitOfWork.SaveChangesAsync(ct);
        }

        return ApiResponse.Ok(ApiMessageHelper.Auth.LogoutSuccess);
    }

    public async Task<ApiResponse> ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken ct = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(userId, ct);
        if (user is null)
        {
            return ApiResponse.Fail(ApiMessageHelper.Auth.AccountNotFound, 404, ApiErrorCodeHelper.NotFound);
        }

        if (!user.IsActive)
        {
            return ApiResponse.Fail(ApiMessageHelper.Auth.AccountDisabled, 403, ApiErrorCodeHelper.Forbidden);
        }

        if (string.IsNullOrWhiteSpace(user.PasswordHash))
        {
            return ApiResponse.Fail(ApiMessageHelper.Auth.PasswordLoginNotSupported, 400, ApiErrorCodeHelper.BadRequest);
        }

        if (!_passwordHasher.VerifyPassword(user, request.CurrentPassword, user.PasswordHash))
        {
            return ApiResponse.Fail(ApiMessageHelper.Auth.InvalidCurrentPassword, 400, ApiErrorCodeHelper.BadRequest);
        }

        if (request.CurrentPassword == request.NewPassword)
        {
            return ApiResponse.Fail(ApiMessageHelper.Auth.NewPasswordSameAsOld, 400, ApiErrorCodeHelper.BadRequest);
        }

        var now = DateTime.UtcNow;
        user.PasswordHash = _passwordHasher.HashPassword(user, request.NewPassword);
        user.UpdatedAt = now;
        _unitOfWork.Users.Update(user);

        await _tokenSessionService.RevokeAllActiveTokensAsync(userId, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse.Ok(ApiMessageHelper.Auth.ChangePasswordSuccess);
    }

    public async Task<ApiResponse> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken ct = default)
    {
        var normalizedEmail = StringHelper.NormalizeEmail(request.Email);
        var user = await _unitOfWork.Users.FirstOrDefaultAsync(x => x.Email == normalizedEmail, ct);

        if (user is not null && user.IsActive)
        {
            await _otpService.CreateAndSendResetOtpAsync(user, ct);
        }

        return ApiResponse.Ok(ApiMessageHelper.Auth.ForgotPasswordSuccess);
    }

    public async Task<ApiResponse> VerifyResetOtpAsync(VerifyOtpRequest request, CancellationToken ct = default)
    {
        var (_, _, error) = await _otpService.ValidateResetOtpAsync(request.Email, request.Otp, ct);
        return error ?? ApiResponse.Ok(ApiMessageHelper.Auth.VerifyOtpSuccess);
    }

    public async Task<ApiResponse> ResetPasswordAsync(ResetPasswordRequest request, CancellationToken ct = default)
    {
        var (user, otpEntity, error) = await _otpService.ValidateResetOtpAsync(request.Email, request.Otp, ct);
        if (error is not null || user is null || otpEntity is null)
        {
            return error ?? ApiResponse.Fail(ApiMessageHelper.Auth.InvalidOrExpiredOtp, 400, ApiErrorCodeHelper.BadRequest);
        }

        var now = DateTime.UtcNow;
        _otpService.MarkUsed(otpEntity, now);
        _unitOfWork.PasswordResetOtps.Update(otpEntity);

        user.PasswordHash = _passwordHasher.HashPassword(user, request.NewPassword);
        user.UpdatedAt = now;
        _unitOfWork.Users.Update(user);

        await _tokenSessionService.RevokeAllActiveTokensAsync(user.Id, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ApiResponse.Ok(ApiMessageHelper.Auth.ResetPasswordSuccess);
    }

    public async Task<ApiResponse<UserProfileResponse>> GetProfileAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _unitOfWork.Users.GetByIdAsync(userId, ct);
        if (user is null)
        {
            return ApiResponse<UserProfileResponse>.Fail(ApiMessageHelper.Auth.AccountNotFound, 404, ApiErrorCodeHelper.NotFound);
        }

        return ApiResponse<UserProfileResponse>.Ok(user.ToUserProfileResponse(), ApiMessageHelper.Auth.GetProfileSuccess);
    }

    private static string? TrimToMaxLength(string? value, int maxLength)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            return null;
        }

        var trimmed = value.Trim();
        return trimmed.Length <= maxLength ? trimmed : trimmed[..maxLength];
    }
}
