using Microsoft.Extensions.DependencyInjection;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Application.Services;

namespace PetCareVN_BE.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddScoped<ITokenSessionService, TokenSessionService>();
        services.AddScoped<IOtpService, OtpService>();
        services.AddScoped<IAuthService, AuthService>();
        return services;
    }
}
