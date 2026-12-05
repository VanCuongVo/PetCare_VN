namespace PetCareVN_BE.Application.Common.Interfaces;

public interface ICurrentUserService
{
    Guid? UserId { get; }
    string? Email { get; }
    string? Role { get; }
    string? TokenJti { get; }
    DateTime? TokenExpiresAtUtc { get; }
    bool IsAuthenticated { get; }
}
