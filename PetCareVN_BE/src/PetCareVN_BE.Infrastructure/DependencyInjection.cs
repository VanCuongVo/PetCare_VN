using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Json;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Http;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Tokens;
using PetCareVN_BE.Application.Common.Interfaces;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.Common.Settings;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Infrastructure.ExternalServices;
using PetCareVN_BE.Infrastructure.Identity;
using PetCareVN_BE.Infrastructure.Persistence.Context;
using PetCareVN_BE.Infrastructure.Persistence.Repositories;
using PetCareVN_BE.Infrastructure.Services;

namespace PetCareVN_BE.Infrastructure;

public static class DependencyInjection
{
    private const string AuthErrorMessageKey = "AuthErrorMessage";
    private const string AuthErrorCodeKey = "AuthErrorCode";

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping
    };

    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection");
        services.AddDbContext<AppDbContext>(options =>
            options.UseNpgsql(connectionString));

        services.Configure<JwtSettings>(configuration.GetSection(JwtSettings.SectionName));
        services.Configure<BrevoSettings>(configuration.GetSection(BrevoSettings.SectionName));
        services.Configure<FirebaseSettings>(configuration.GetSection(FirebaseSettings.SectionName));
        services.Configure<OtpSettings>(configuration.GetSection(OtpSettings.SectionName));
        services.Configure<RedisSettings>(configuration.GetSection(RedisSettings.SectionName));
        services.Configure<StorageSettings>(configuration.GetSection(StorageSettings.SectionName));
        services.Configure<GeminiSettings>(configuration.GetSection(GeminiSettings.SectionName));

        var redisSettings = configuration.GetSection(RedisSettings.SectionName).Get<RedisSettings>() ?? new RedisSettings();
        services.AddStackExchangeRedisCache(options =>
        {
            options.Configuration = redisSettings.ConnectionString;
            options.InstanceName = redisSettings.InstanceName;
        });

        var jwtSettings = configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>()
            ?? throw new InvalidOperationException("JwtSettings configuration is missing.");

        if (string.IsNullOrWhiteSpace(jwtSettings.SecretKey) || jwtSettings.SecretKey.Length < 32)
        {
            throw new InvalidOperationException("JwtSettings:SecretKey must be at least 32 characters long.");
        }

        services.AddAuthentication(options =>
            {
                options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
                options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
            })
            .AddJwtBearer(options =>
            {
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidateAudience = true,
                    ValidateLifetime = true,
                    ValidateIssuerSigningKey = true,
                    ValidIssuer = jwtSettings.Issuer,
                    ValidAudience = jwtSettings.Audience,
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.SecretKey)),
                    ClockSkew = TimeSpan.Zero
                };

                options.Events = new JwtBearerEvents
                {
                    OnTokenValidated = async context =>
                    {
                        var principal = context.Principal;
                        if (principal is null)
                        {
                            return;
                        }

                        var userIdRaw = principal.FindFirstValue(ClaimTypes.NameIdentifier)
                                        ?? principal.FindFirstValue(JwtRegisteredClaimNames.Sub);
                        if (!Guid.TryParse(userIdRaw, out var userId))
                        {
                            return;
                        }

                        var jti = principal.FindFirstValue(JwtRegisteredClaimNames.Jti);
                        long? issuedAtMs = null;
                        if (long.TryParse(principal.FindFirstValue(JwtTokenService.IssuedAtMsClaimType), out var parsedMs))
                        {
                            issuedAtMs = parsedMs;
                        }
                        else if (long.TryParse(principal.FindFirstValue(JwtRegisteredClaimNames.Iat), out var parsedSec))
                        {
                            issuedAtMs = parsedSec * 1000L;
                        }

                        var blacklistService = context.HttpContext.RequestServices.GetRequiredService<ITokenBlacklistService>();
                        var isBlacklisted = await blacklistService.IsAccessTokenBlacklistedAsync(
                            jti,
                            userId,
                            issuedAtMs,
                            context.HttpContext.RequestAborted);

                        if (isBlacklisted)
                        {
                            context.HttpContext.Items[AuthErrorMessageKey] = ApiMessageHelper.Auth.TokenRevoked;
                            context.HttpContext.Items[AuthErrorCodeKey] = ApiErrorCodeHelper.TokenRevoked;
                            context.Fail(ApiMessageHelper.Auth.TokenRevoked);
                        }
                    },
                    OnChallenge = async context =>
                    {
                        context.HandleResponse();
                        context.Response.StatusCode = StatusCodes.Status401Unauthorized;
                        context.Response.ContentType = "application/json";

                        var customMessage = context.HttpContext.Items[AuthErrorMessageKey] as string;
                        var customErrorCode = context.HttpContext.Items[AuthErrorCodeKey] as string;

                        var payload = !string.IsNullOrWhiteSpace(customMessage)
                            ? ApiResponse.Fail(customMessage, StatusCodes.Status401Unauthorized, customErrorCode)
                            : ApiResponse.FromStatusCode(StatusCodes.Status401Unauthorized);

                        await context.Response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
                    },
                    OnForbidden = async context =>
                    {
                        context.Response.StatusCode = StatusCodes.Status403Forbidden;
                        context.Response.ContentType = "application/json";
                        var payload = ApiResponse.FromStatusCode(StatusCodes.Status403Forbidden);
                        await context.Response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
                    }
                };
            });

        services.AddHttpContextAccessor();
        services.AddScoped<ICurrentUserService, CurrentUserService>();

        services.AddScoped(typeof(IGenericRepository<>), typeof(GenericRepository<>));
        services.AddScoped<IPetRepository, PetRepository>();
        services.AddScoped<IMedicalRecordRepository, MedicalRecordRepository>();
        services.AddScoped<IPetShareProfileRepository, PetShareProfileRepository>();
        services.AddScoped<IUnitOfWork, UnitOfWork>();

        services.AddScoped<ICacheService, RedisCacheService>();
        services.AddScoped<IRateLimitService, RedisRateLimitService>();
        services.AddScoped<IFileStorageService, LocalFileStorageService>();

        var geminiSettings = configuration.GetSection(GeminiSettings.SectionName).Get<GeminiSettings>() ?? new GeminiSettings();
        services.AddHttpClient<IMedicalOcrService, GeminiOcrService>(client =>
        {
            var baseUrl = string.IsNullOrWhiteSpace(geminiSettings.BaseUrl)
                ? "https://generativelanguage.googleapis.com/"
                : geminiSettings.BaseUrl;
            client.BaseAddress = new Uri(baseUrl);
            client.Timeout = TimeSpan.FromSeconds(Math.Clamp(geminiSettings.TimeoutSeconds, 10, 90));
        });

        services.Configure<VnPaySettings>(configuration.GetSection(VnPaySettings.SectionName));
        services.AddScoped<IVnPayService, VnPayService>();
        services.AddHttpClient<ISymptomTriageAiService, GeminiSymptomTriageService>(client =>
        {
            var baseUrl = string.IsNullOrWhiteSpace(geminiSettings.BaseUrl)
                ? "https://generativelanguage.googleapis.com/"
                : geminiSettings.BaseUrl;
            client.BaseAddress = new Uri(baseUrl);
            client.Timeout = TimeSpan.FromSeconds(90);
        });

        services.AddScoped<IJwtTokenService, JwtTokenService>();
        services.AddScoped<ITokenBlacklistService, RedisTokenBlacklistService>();
        services.AddSingleton<IPasswordHasherService, PasswordHasherService>();
        services.AddSingleton<IFirebaseAuthService, FirebaseAuthService>();
        services.AddHttpClient<IEmailService, BrevoEmailService>(client =>
        {
            client.BaseAddress = new Uri("https://api.brevo.com/");
            client.Timeout = TimeSpan.FromSeconds(15);
        });

        return services;
    }
}
