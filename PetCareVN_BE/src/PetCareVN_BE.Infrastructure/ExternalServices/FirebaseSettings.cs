namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class FirebaseSettings
{
    public const string SectionName = "Firebase";

    public string CredentialPath { get; set; } = "firebase-adminsdk.json";
    public string? CredentialJson { get; set; }
}
