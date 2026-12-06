namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class BrevoSettings
{
    public const string SectionName = "Brevo";

    public bool Enabled { get; set; }
    public string ApiKey { get; set; } = string.Empty;
    public string SenderEmail { get; set; } = string.Empty;
    public string SenderName { get; set; } = "PetCareVN";
}
