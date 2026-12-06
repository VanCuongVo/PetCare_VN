namespace PetCareVN_BE.Application.Interfaces.Services;

public sealed record FirebaseUserInfo(
    string Uid,
    string Email,
    bool EmailVerified,
    string? FullName,
    string? AvatarUrl);

public interface IFirebaseAuthService
{
    Task<FirebaseUserInfo?> VerifyIdTokenAsync(string idToken, CancellationToken ct = default);
}
