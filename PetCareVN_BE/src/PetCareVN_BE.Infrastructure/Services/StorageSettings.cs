namespace PetCareVN_BE.Infrastructure.Services;

public class StorageSettings
{
    public const string SectionName = "Storage";

    public string RootFolder { get; set; } = "wwwroot";
    public string UploadsFolder { get; set; } = "uploads";
    public long MaxImageSizeBytes { get; set; } = 5 * 1024 * 1024; // 5 MB
}
