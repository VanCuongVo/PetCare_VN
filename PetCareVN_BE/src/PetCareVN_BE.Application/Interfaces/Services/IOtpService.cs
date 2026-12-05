using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IOtpService
{
    Task CreateAndSendResetOtpAsync(User user, CancellationToken ct = default);
    Task<(User? User, PasswordResetOtp? Otp, ApiResponse? Error)> ValidateResetOtpAsync(string email, string otpCode, CancellationToken ct = default);
    void MarkUsed(PasswordResetOtp otpEntity, DateTime usedAt);
}
