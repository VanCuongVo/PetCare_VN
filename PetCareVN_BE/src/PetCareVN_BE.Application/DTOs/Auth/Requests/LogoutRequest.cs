namespace PetCareVN_BE.Application.DTOs.Auth.Requests;

public class LogoutRequest
{
    public string? RefreshToken { get; set; }
    public bool LogoutAllDevices { get; set; } = false;
}
