namespace PetCareVN_BE.Application.Interfaces.Services;

public interface IFileStorageService
{
    Task<string> UploadImageAsync(
        Stream fileStream,
        string fileName,
        string contentType,
        string folder,
        CancellationToken ct = default);

    Task DeleteFileAsync(string? fileUrl, CancellationToken ct = default);
}
