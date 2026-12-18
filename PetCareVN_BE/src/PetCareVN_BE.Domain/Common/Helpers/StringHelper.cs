namespace PetCareVN_BE.Domain.Common.Helpers;

public static class StringHelper
{
    public static string NormalizeEmail(string email) => email.Trim().ToLowerInvariant();

    public static string NormalizeCode(string code) => code.Trim().ToUpperInvariant();

    public static string? NormalizeNullable(string? value) =>
        string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
