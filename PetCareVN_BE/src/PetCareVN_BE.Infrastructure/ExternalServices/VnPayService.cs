using System.Globalization;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Domain.Entities;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class VnPaySettings
{
    public const string SectionName = "VnPay";

    public string TmnCode { get; set; } = string.Empty;
    public string HashSecret { get; set; } = string.Empty;
    public string PaymentUrl { get; set; } = "https://sandbox.vnpaytest.vn/paymentv2/vpcpay.html";
    public string ReturnUrl { get; set; } = "http://localhost:5050/api/payments/vnpay/return";
    public string Version { get; set; } = "2.1.0";
    public string Command { get; set; } = "pay";
    public string CurrCode { get; set; } = "VND";
    public string Locale { get; set; } = "vn";
}

public interface IVnPayService
{
    bool IsConfigured { get; }
    string CreatePaymentUrl(AiPackageOrder order, string ipAddress, string orderInfo);
    bool VerifySignature(IReadOnlyDictionary<string, string> queryParams);
}

public class VnPayService : IVnPayService
{
    private readonly VnPaySettings _settings;

    public VnPayService(IOptions<VnPaySettings> options)
    {
        _settings = options.Value;
    }

    public bool IsConfigured =>
        !string.IsNullOrWhiteSpace(_settings.TmnCode) &&
        !string.IsNullOrWhiteSpace(_settings.HashSecret);

    public string CreatePaymentUrl(AiPackageOrder order, string ipAddress, string orderInfo)
    {
        var vnNow = DateTime.UtcNow.AddHours(7);
        var expire = vnNow.AddMinutes(15);
        var amount = ((long)Math.Round(order.AmountVnd * 100m)).ToString(CultureInfo.InvariantCulture);

        var data = new SortedDictionary<string, string>(StringComparer.Ordinal)
        {
            ["vnp_Version"] = _settings.Version,
            ["vnp_Command"] = _settings.Command,
            ["vnp_TmnCode"] = _settings.TmnCode.Trim(),
            ["vnp_Amount"] = amount,
            ["vnp_CreateDate"] = vnNow.ToString("yyyyMMddHHmmss", CultureInfo.InvariantCulture),
            ["vnp_CurrCode"] = _settings.CurrCode,
            ["vnp_IpAddr"] = string.IsNullOrWhiteSpace(ipAddress) ? "127.0.0.1" : ipAddress,
            ["vnp_Locale"] = _settings.Locale,
            ["vnp_OrderInfo"] = orderInfo,
            ["vnp_OrderType"] = "other",
            ["vnp_ReturnUrl"] = _settings.ReturnUrl,
            ["vnp_TxnRef"] = order.OrderCode,
            ["vnp_ExpireDate"] = expire.ToString("yyyyMMddHHmmss", CultureInfo.InvariantCulture)
        };

        var query = BuildEncodedQuery(data);
        var hash = ComputeHmacSha512(_settings.HashSecret.Trim(), query);
        return $"{_settings.PaymentUrl}?{query}&vnp_SecureHash={hash}";
    }

    public bool VerifySignature(IReadOnlyDictionary<string, string> queryParams)
    {
        if (!queryParams.TryGetValue("vnp_SecureHash", out var receivedHash) ||
            string.IsNullOrWhiteSpace(receivedHash))
        {
            return false;
        }

        var filtered = new SortedDictionary<string, string>(StringComparer.Ordinal);
        foreach (var kv in queryParams)
        {
            if (kv.Key.StartsWith("vnp_", StringComparison.Ordinal) &&
                kv.Key != "vnp_SecureHash" &&
                kv.Key != "vnp_SecureHashType" &&
                !string.IsNullOrEmpty(kv.Value))
            {
                filtered[kv.Key] = kv.Value;
            }
        }

        var signData = BuildEncodedQuery(filtered);
        var expectedHash = ComputeHmacSha512(_settings.HashSecret.Trim(), signData);

        var a = Encoding.UTF8.GetBytes(expectedHash.ToLowerInvariant());
        var b = Encoding.UTF8.GetBytes(receivedHash.Trim().ToLowerInvariant());
        return a.Length == b.Length && CryptographicOperations.FixedTimeEquals(a, b);
    }

    private static string BuildEncodedQuery(SortedDictionary<string, string> data)
    {
        var sb = new StringBuilder();
        foreach (var kv in data)
        {
            if (string.IsNullOrEmpty(kv.Value)) continue;
            if (sb.Length > 0) sb.Append('&');
            sb.Append(WebUtility.UrlEncode(kv.Key));
            sb.Append('=');
            sb.Append(WebUtility.UrlEncode(kv.Value));
        }
        return sb.ToString();
    }

    private static string ComputeHmacSha512(string key, string data)
    {
        var keyBytes = Encoding.UTF8.GetBytes(key);
        var dataBytes = Encoding.UTF8.GetBytes(data);
        using var hmac = new HMACSHA512(keyBytes);
        var hashBytes = hmac.ComputeHash(dataBytes);
        return Convert.ToHexString(hashBytes).ToLowerInvariant();
    }
}
