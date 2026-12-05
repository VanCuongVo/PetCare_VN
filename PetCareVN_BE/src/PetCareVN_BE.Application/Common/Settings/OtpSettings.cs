namespace PetCareVN_BE.Application.Common.Settings;

public class OtpSettings
{
    public const string SectionName = "OtpSettings";

    public int ExpiryMinutes { get; set; } = 10;
    public int MaxAttempts { get; set; } = 5;
    public int Length { get; set; } = 6;
}
