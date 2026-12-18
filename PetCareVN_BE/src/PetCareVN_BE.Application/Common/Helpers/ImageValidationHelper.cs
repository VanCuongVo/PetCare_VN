using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.Application.Common.Helpers;

public static class ImageValidationHelper
{
    public const long DefaultMaxImageBytes = 5 * 1024 * 1024; // 5 MB

    public static async Task<(byte[] Bytes, string Extension, string MimeType)> ReadAndValidateImageAsync(
        Stream stream,
        long maxBytes = DefaultMaxImageBytes,
        CancellationToken ct = default)
    {
        if (stream is null)
        {
            throw new AppException(ApiMessageHelper.File.EmptyFile, 400, ApiErrorCodeHelper.BadRequest);
        }

        using var memory = new MemoryStream();
        var chunk = new byte[81920];
        long totalRead = 0;

        int bytesRead;
        while ((bytesRead = await stream.ReadAsync(chunk, ct)) > 0)
        {
            totalRead += bytesRead;
            if (totalRead > maxBytes)
            {
                throw new AppException(ApiMessageHelper.File.FileTooLarge, 400, ApiErrorCodeHelper.FileTooLarge);
            }

            memory.Write(chunk, 0, bytesRead);
        }

        var bytes = memory.ToArray();
        if (bytes.Length == 0)
        {
            throw new AppException(ApiMessageHelper.File.EmptyFile, 400, ApiErrorCodeHelper.BadRequest);
        }

        var detected = DetectImageFormat(bytes);
        if (detected is null)
        {
            throw new AppException(ApiMessageHelper.File.InvalidImageType, 400, ApiErrorCodeHelper.InvalidFileType);
        }

        return (bytes, detected.Value.Extension, detected.Value.MimeType);
    }

    public static (string Extension, string MimeType)? DetectImageFormat(byte[] bytes)
    {
        // JPEG: FF D8 FF
        if (bytes.Length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF)
        {
            return (".jpg", "image/jpeg");
        }

        // PNG: 89 50 4E 47 0D 0A 1A 0A
        if (bytes.Length >= 8
            && bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47
            && bytes[4] == 0x0D && bytes[5] == 0x0A && bytes[6] == 0x1A && bytes[7] == 0x0A)
        {
            return (".png", "image/png");
        }

        // WebP: RIFF....WEBP
        if (bytes.Length >= 12
            && bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46
            && bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50)
        {
            return (".webp", "image/webp");
        }

        return null;
    }
}
