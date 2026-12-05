using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.Common.Settings;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Services;

public class OtpService : IOtpService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IJwtTokenService _jwtTokenService;
    private readonly IEmailService _emailService;
    private readonly OtpSettings _otpSettings;

    public OtpService(
        IUnitOfWork unitOfWork,
        IJwtTokenService jwtTokenService,
        IEmailService emailService,
        IOptions<OtpSettings> otpOptions)
    {
        _unitOfWork = unitOfWork;
        _jwtTokenService = jwtTokenService;
        _emailService = emailService;
        _otpSettings = otpOptions.Value;
    }

    public async Task CreateAndSendResetOtpAsync(User user, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        var existingOtps = await _unitOfWork.PasswordResetOtps.FindAsync(
            x => x.UserId == user.Id && !x.IsUsed && x.ExpiresAt > now,
            ct);

        foreach (var existingOtp in existingOtps)
        {
            MarkUsed(existingOtp, now);
        }

        if (existingOtps.Count > 0)
        {
            _unitOfWork.PasswordResetOtps.UpdateRange(existingOtps);
        }

        var otpCode = SecurityHelper.GenerateNumericOtp(_otpSettings.Length);
        var otpEntity = new PasswordResetOtp
        {
            UserId = user.Id,
            OtpHash = _jwtTokenService.HashToken(otpCode),
            ExpiresAt = now.AddMinutes(_otpSettings.ExpiryMinutes),
            IsUsed = false,
            AttemptCount = 0,
            CreatedAt = now
        };

        await _unitOfWork.PasswordResetOtps.AddAsync(otpEntity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        await _emailService.SendPasswordResetOtpAsync(user.Email, user.FullName, otpCode, _otpSettings.ExpiryMinutes, ct);
    }

    public async Task<(User? User, PasswordResetOtp? Otp, ApiResponse? Error)> ValidateResetOtpAsync(
        string email,
        string otpCode,
        CancellationToken ct = default)
    {
        var normalizedEmail = StringHelper.NormalizeEmail(email);
        var user = await _unitOfWork.Users.FirstOrDefaultAsync(x => x.Email == normalizedEmail, ct);

        if (user is null || !user.IsActive)
        {
            return (null, null, ApiResponse.Fail(ApiMessageHelper.Auth.InvalidOrExpiredOtp, 400, ApiErrorCodeHelper.BadRequest));
        }

        var now = DateTime.UtcNow;
        var otpEntity = await _unitOfWork.PasswordResetOtps.FirstOrDefaultAsync(
            x => x.UserId == user.Id && !x.IsUsed && x.ExpiresAt > now,
            q => q.OrderByDescending(x => x.CreatedAt),
            ct);

        if (otpEntity is null || otpEntity.IsUsed || otpEntity.IsExpired)
        {
            return (null, null, ApiResponse.Fail(ApiMessageHelper.Auth.InvalidOrExpiredOtp, 400, ApiErrorCodeHelper.BadRequest));
        }

        if (otpEntity.AttemptCount >= _otpSettings.MaxAttempts)
        {
            MarkUsed(otpEntity, now);
            _unitOfWork.PasswordResetOtps.Update(otpEntity);
            await _unitOfWork.SaveChangesAsync(ct);
            return (null, null, ApiResponse.Fail(ApiMessageHelper.Auth.OtpMaxAttemptsExceeded, 400, ApiErrorCodeHelper.BadRequest));
        }

        var incomingHash = _jwtTokenService.HashToken(otpCode.Trim());
        var isMatch = SecurityHelper.FixedTimeEquals(incomingHash, otpEntity.OtpHash);

        if (!isMatch)
        {
            otpEntity.AttemptCount++;
            otpEntity.UpdatedAt = now;
            if (otpEntity.AttemptCount >= _otpSettings.MaxAttempts)
            {
                MarkUsed(otpEntity, now);
            }

            _unitOfWork.PasswordResetOtps.Update(otpEntity);
            await _unitOfWork.SaveChangesAsync(ct);

            return (null, null, ApiResponse.Fail(ApiMessageHelper.Auth.IncorrectOtp, 400, ApiErrorCodeHelper.BadRequest));
        }

        return (user, otpEntity, null);
    }

    public void MarkUsed(PasswordResetOtp otpEntity, DateTime usedAt)
    {
        otpEntity.IsUsed = true;
        otpEntity.UsedAt = usedAt;
        otpEntity.UpdatedAt = usedAt;
    }
}
