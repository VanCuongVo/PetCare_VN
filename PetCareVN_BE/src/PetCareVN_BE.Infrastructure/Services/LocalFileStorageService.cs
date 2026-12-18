using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Common.Helpers;
using PetCareVN_BE.Application.Interfaces.Services;

namespace PetCareVN_BE.Infrastructure.Services;

public class LocalFileStorageService : IFileStorageService
{
    private readonly StorageSettings _settings;
    private readonly ILogger<LocalFileStorageService> _logger;

    public LocalFileStorageService(
        IOptions<StorageSettings> options,
        ILogger<LocalFileStorageService> logger)
    {
        _settings = options.Value;
        _logger = logger;
    }

    public async Task<string> UploadImageAsync(
        Stream fileStream,
        string fileName,
        string contentType,
        string folder,
        CancellationToken ct = default)
    {
        var maxBytes = _settings.MaxImageSizeBytes > 0 ? _settings.MaxImageSizeBytes : ImageValidationHelper.DefaultMaxImageBytes;
        var (buffer, extension, _) = await ImageValidationHelper.ReadAndValidateImageAsync(fileStream, maxBytes, ct);

        var safeFolder = SanitizeFolder(folder);
        var now = DateTime.UtcNow;
        var relativeSegments = Path.Combine(
            _settings.UploadsFolder,
            safeFolder,
            now.ToString("yyyy"),
            now.ToString("MM"));

        var webRoot = ResolveWebRootPath();
        var targetDirectory = Path.Combine(webRoot, relativeSegments);
        Directory.CreateDirectory(targetDirectory);

        var generatedFileName = $"{Guid.NewGuid():N}{extension}";
        var fullFilePath = Path.Combine(targetDirectory, generatedFileName);

        await File.WriteAllBytesAsync(fullFilePath, buffer, ct);

        var publicUrl = $"/{_settings.UploadsFolder.Trim('/')}/{safeFolder.Replace('\\', '/')}/{now:yyyy}/{now:MM}/{generatedFileName}";
        return publicUrl;
    }

    public Task DeleteFileAsync(string? fileUrl, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(fileUrl))
        {
            return Task.CompletedTask;
        }

        try
        {
            var normalizedPrefix = $"/{_settings.UploadsFolder.Trim('/')}/";
            if (!fileUrl.StartsWith(normalizedPrefix, StringComparison.OrdinalIgnoreCase))
            {
                return Task.CompletedTask;
            }

            var webRoot = ResolveWebRootPath();
            var uploadsRoot = Path.GetFullPath(Path.Combine(webRoot, _settings.UploadsFolder));
            var relativePath = fileUrl.TrimStart('/').Replace('/', Path.DirectorySeparatorChar);
            var fullPath = Path.GetFullPath(Path.Combine(webRoot, relativePath));

            if (!fullPath.StartsWith(uploadsRoot, StringComparison.OrdinalIgnoreCase))
            {
                return Task.CompletedTask;
            }

            if (File.Exists(fullPath))
            {
                File.Delete(fullPath);
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to delete local file at {FileUrl}.", fileUrl);
        }

        return Task.CompletedTask;
    }

    private string ResolveWebRootPath()
    {
        return Path.IsPathRooted(_settings.RootFolder)
            ? _settings.RootFolder
            : Path.Combine(Directory.GetCurrentDirectory(), _settings.RootFolder);
    }

    private static string SanitizeFolder(string folder)
    {
        var cleaned = (folder ?? string.Empty)
            .Replace('\\', '/')
            .Trim('/');

        if (string.IsNullOrWhiteSpace(cleaned) || cleaned.Contains("..", StringComparison.Ordinal))
        {
            return "misc";
        }

        return cleaned;
    }
}
