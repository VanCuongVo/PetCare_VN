using FirebaseAdmin;
using FirebaseAdmin.Auth;
using Google.Apis.Auth.OAuth2;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class FirebaseAuthService : IFirebaseAuthService
{
    private static readonly object InitLock = new();

    private readonly FirebaseSettings _settings;
    private readonly ILogger<FirebaseAuthService> _logger;

    public FirebaseAuthService(IOptions<FirebaseSettings> options, ILogger<FirebaseAuthService> logger)
    {
        _settings = options.Value;
        _logger = logger;
    }

    public async Task<FirebaseUserInfo?> VerifyIdTokenAsync(string idToken, CancellationToken ct = default)
    {
        var app = GetOrInitializeApp();
        var auth = FirebaseAuth.GetAuth(app);

        try
        {
            var decodedToken = await auth.VerifyIdTokenAsync(idToken, checkRevoked: true, cancellationToken: ct);

            var email = GetStringClaim(decodedToken.Claims, "email");
            if (string.IsNullOrWhiteSpace(email))
            {
                _logger.LogWarning("Firebase ID token cho UID {Uid} không có email claim.", decodedToken.Uid);
                return null;
            }

            var emailVerified = GetBoolClaim(decodedToken.Claims, "email_verified");
            var fullName = GetStringClaim(decodedToken.Claims, "name");
            var avatarUrl = GetStringClaim(decodedToken.Claims, "picture");

            return new FirebaseUserInfo(
                decodedToken.Uid,
                email,
                emailVerified,
                fullName,
                avatarUrl);
        }
        catch (FirebaseAuthException ex)
        {
            _logger.LogWarning(ex, "Xác thực Firebase ID token thất bại ({ErrorCode}).", ex.AuthErrorCode);
            return null;
        }
    }

    private FirebaseApp GetOrInitializeApp()
    {
        if (FirebaseApp.DefaultInstance is not null)
        {
            return FirebaseApp.DefaultInstance;
        }

        lock (InitLock)
        {
            if (FirebaseApp.DefaultInstance is not null)
            {
                return FirebaseApp.DefaultInstance;
            }

            var credential = ResolveCredential();
            return FirebaseApp.Create(new AppOptions { Credential = credential });
        }
    }

    private GoogleCredential ResolveCredential()
    {
        if (!string.IsNullOrWhiteSpace(_settings.CredentialJson))
        {
            return CredentialFactory.FromJson<ServiceAccountCredential>(_settings.CredentialJson).ToGoogleCredential();
        }

        if (!string.IsNullOrWhiteSpace(_settings.CredentialPath))
        {
            var resolvedPath = ResolveCredentialFilePath(_settings.CredentialPath);
            if (resolvedPath is not null)
            {
                return CredentialFactory.FromFile<ServiceAccountCredential>(resolvedPath).ToGoogleCredential();
            }
        }

        try
        {
            return GoogleCredential.GetApplicationDefault();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Không tìm thấy thông tin cấu hình Firebase Admin SDK (CredentialPath: {Path}).", _settings.CredentialPath);
            throw new AppException(ApiMessageHelper.Auth.FirebaseNotConfigured, 503, ApiErrorCodeHelper.InternalServerError);
        }
    }

    private static string? ResolveCredentialFilePath(string path)
    {
        if (Path.IsPathRooted(path))
        {
            return File.Exists(path) ? path : null;
        }

        var fromCurrentDir = Path.Combine(Directory.GetCurrentDirectory(), path);
        if (File.Exists(fromCurrentDir))
        {
            return fromCurrentDir;
        }

        var fromBaseDir = Path.Combine(AppContext.BaseDirectory, path);
        if (File.Exists(fromBaseDir))
        {
            return fromBaseDir;
        }

        return null;
    }

    private static string? GetStringClaim(IReadOnlyDictionary<string, object> claims, string key)
    {
        return claims.TryGetValue(key, out var value) ? value?.ToString() : null;
    }

    private static bool GetBoolClaim(IReadOnlyDictionary<string, object> claims, string key)
    {
        if (!claims.TryGetValue(key, out var value) || value is null)
        {
            return false;
        }

        return value switch
        {
            bool b => b,
            string s => bool.TryParse(s, out var parsed) && parsed,
            _ => false
        };
    }
}
