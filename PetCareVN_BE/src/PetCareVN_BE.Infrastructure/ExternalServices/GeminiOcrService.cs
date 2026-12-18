using System.Globalization;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class GeminiOcrService : IMedicalOcrService
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNameCaseInsensitive = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    private readonly HttpClient _httpClient;
    private readonly GeminiSettings _settings;
    private readonly ILogger<GeminiOcrService> _logger;

    public GeminiOcrService(
        HttpClient httpClient,
        IOptions<GeminiSettings> options,
        ILogger<GeminiOcrService> logger)
    {
        _httpClient = httpClient;
        _settings = options.Value;
        _logger = logger;
    }

    public async Task<OcrRawExtractionResult> ExtractMedicalRecordsAsync(
        byte[] imageBytes,
        string mimeType,
        string speciesName,
        IReadOnlyList<OcrRecordTypeContext> availableRecordTypes,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(_settings.ApiKey))
        {
            _logger.LogWarning("Gemini API Key is missing. Configure Gemini:ApiKey to enable OCR.");
            throw new AppException(
                ApiMessageHelper.Ocr.NotConfigured,
                503,
                ApiErrorCodeHelper.OcrServiceUnavailable);
        }

        var model = string.IsNullOrWhiteSpace(_settings.Model) ? "gemini-2.5-flash" : _settings.Model.Trim();
        var allowedCodes = availableRecordTypes.Select(t => t.Code).ToList();
        var prompt = BuildPrompt(speciesName, availableRecordTypes);

        var requestPayload = new
        {
            contents = new[]
            {
                new
                {
                    role = "user",
                    parts = new object[]
                    {
                        new
                        {
                            inline_data = new
                            {
                                mime_type = mimeType,
                                data = Convert.ToBase64String(imageBytes)
                            }
                        },
                        new
                        {
                            text = prompt
                        }
                    }
                }
            },
            generationConfig = new
            {
                temperature = 0.1,
                responseMimeType = "application/json",
                responseSchema = new
                {
                    type = "OBJECT",
                    properties = new
                    {
                        warnings = new
                        {
                            type = "ARRAY",
                            items = new { type = "STRING" }
                        },
                        items = new
                        {
                            type = "ARRAY",
                            items = new
                            {
                                type = "OBJECT",
                                properties = new
                                {
                                    recordTypeCode = new
                                    {
                                        type = "STRING",
                                        @enum = allowedCodes
                                    },
                                    title = new { type = "STRING" },
                                    eventDate = new { type = "STRING", nullable = true },
                                    nextDueDate = new { type = "STRING", nullable = true },
                                    clinicName = new { type = "STRING", nullable = true },
                                    veterinarianName = new { type = "STRING", nullable = true },
                                    notes = new { type = "STRING", nullable = true },
                                    confidence = new { type = "NUMBER" },
                                    lowConfidenceFields = new
                                    {
                                        type = "ARRAY",
                                        items = new { type = "STRING" }
                                    }
                                },
                                required = new[] { "recordTypeCode", "title", "confidence", "lowConfidenceFields" }
                            }
                        }
                    },
                    required = new[] { "warnings", "items" }
                }
            }
        };

        using var httpRequest = new HttpRequestMessage(HttpMethod.Post, $"v1beta/models/{model}:generateContent");
        httpRequest.Headers.Add("x-goog-api-key", _settings.ApiKey.Trim());
        httpRequest.Content = new StringContent(
            JsonSerializer.Serialize(requestPayload, JsonOptions),
            Encoding.UTF8,
            "application/json");

        HttpResponseMessage response;
        try
        {
            response = await _httpClient.SendAsync(httpRequest, ct);
        }
        catch (OperationCanceledException) when (!ct.IsCancellationRequested)
        {
            _logger.LogWarning("Gemini OCR request timed out for model {Model}.", model);
            throw new AppException(
                ApiMessageHelper.Ocr.ServiceUnavailable,
                503,
                ApiErrorCodeHelper.OcrServiceUnavailable);
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex, "Network error calling Gemini OCR API for model {Model}.", model);
            throw new AppException(
                ApiMessageHelper.Ocr.ServiceUnavailable,
                503,
                ApiErrorCodeHelper.OcrServiceUnavailable);
        }

        using (response)
        {
            var body = await response.Content.ReadAsStringAsync(ct);

            if (!response.IsSuccessStatusCode)
            {
                _logger.LogError(
                    "Gemini OCR API returned HTTP {StatusCode}: {ErrorBody}",
                    (int)response.StatusCode,
                    body);

                throw new AppException(
                    ApiMessageHelper.Ocr.ServiceUnavailable,
                    503,
                    ApiErrorCodeHelper.OcrServiceUnavailable);
            }

            return ParseGeminiResponse(body);
        }
    }

    private static string BuildPrompt(string speciesName, IReadOnlyList<OcrRecordTypeContext> recordTypes)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        var typeLines = string.Join("\n", recordTypes.Select(t => $"- {t.Code}: {t.Name}"));

        return $"""
            Bạn là trợ lý OCR chuyên đọc sổ tiêm phòng thú cưng, tem nhãn vắc-xin và hóa đơn/toa thuốc phòng khám thú y tại Việt Nam.
            Thông tin ngữ cảnh:
            - Loài thú cưng: {speciesName}
            - Ngày hiện tại: {today}
            - Danh sách mã phân loại hợp lệ (recordTypeCode):
            {typeLines}

            Nhiệm vụ:
            1. Đọc toàn bộ ảnh (kể cả chữ viết tay bác sĩ, tem nhãn vắc-xin dán trên sổ như Nobivac, Vanguard, Rabisin, Purevax, Recombitek, NexGard, Bravecto, Simparica, Drontal...).
            2. Nếu ảnh có nhiều mũi tiêm, nhiều loại thuốc hoặc nhiều dịch vụ y tế, tách mỗi mục thành 1 phần tử riêng trong mảng "items".
            3. Trích xuất cho từng mục:
               - recordTypeCode: bắt buộc chọn đúng 1 mã trong danh sách mã phân loại hợp lệ ở trên.
               - title: tên vắc-xin, tên thuốc tẩy giun/trị ve rận, hoặc nội dung khám/dịch vụ (ngắn gọn, rõ ràng, giữ nguyên tên thương mại nếu đọc được).
               - eventDate: ngày tiêm / ngày khám định dạng YYYY-MM-DD (nếu không thấy để null; nếu ghi tắt dd/MM hoặc dd/MM/yy hãy suy luận năm hợp lý theo ngày hiện tại).
               - nextDueDate: ngày hẹn tái chủng / tái khám định dạng YYYY-MM-DD (nếu không có để null; phải >= eventDate).
               - clinicName: tên phòng khám thú y nếu có trên sổ/hóa đơn (nếu không có để null).
               - veterinarianName: tên bác sĩ thú y nếu có (nếu không có để null).
               - notes: số lô vắc-xin (Batch/Lot), liều lượng, cân nặng ghi trên sổ, hoặc chẩn đoán ngắn nếu có.
               - confidence: độ tin cậy từ 0.0 đến 1.0.
               - lowConfidenceFields: danh sách tên các trường bị mờ/khó đọc cần người dùng kiểm tra kỹ (ví dụ: ["eventDate", "nextDueDate"]).
            4. Ghi các lưu ý ngắn bằng tiếng Việt vào mảng "warnings" nếu ảnh bị mờ, nghiêng hoặc thiếu thông tin.
            5. Nếu ảnh không phải giấy tờ y tế thú cưng hoặc hoàn toàn không đọc được thông tin nào, trả về "items": [] và giải thích lý do trong "warnings".
            Chỉ trả về JSON đúng theo schema đã yêu cầu.
            """;
    }

    private OcrRawExtractionResult ParseGeminiResponse(string responseBody)
    {
        try
        {
            using var doc = JsonDocument.Parse(responseBody);
            if (!doc.RootElement.TryGetProperty("candidates", out var candidates)
                || candidates.ValueKind != JsonValueKind.Array
                || candidates.GetArrayLength() == 0)
            {
                return new OcrRawExtractionResult(new List<string>(), new List<OcrRawExtractedItem>());
            }

            var firstCandidate = candidates[0];
            if (!firstCandidate.TryGetProperty("content", out var content)
                || !content.TryGetProperty("parts", out var parts)
                || parts.ValueKind != JsonValueKind.Array
                || parts.GetArrayLength() == 0)
            {
                return new OcrRawExtractionResult(new List<string>(), new List<OcrRawExtractedItem>());
            }

            string? jsonText = null;
            foreach (var part in parts.EnumerateArray())
            {
                if (part.TryGetProperty("text", out var textElement) && textElement.ValueKind == JsonValueKind.String)
                {
                    var candidateText = textElement.GetString();
                    if (!string.IsNullOrWhiteSpace(candidateText))
                    {
                        jsonText = candidateText.Trim();
                        break;
                    }
                }
            }

            if (string.IsNullOrWhiteSpace(jsonText))
            {
                return new OcrRawExtractionResult(new List<string>(), new List<OcrRawExtractedItem>());
            }

            jsonText = StripMarkdownCodeFence(jsonText);

            var parsed = JsonSerializer.Deserialize<GeminiStructuredOutput>(jsonText, JsonOptions);
            if (parsed is null)
            {
                return new OcrRawExtractionResult(new List<string>(), new List<OcrRawExtractedItem>());
            }

            var items = new List<OcrRawExtractedItem>();
            foreach (var raw in parsed.Items ?? new List<GeminiExtractedItem>())
            {
                if (string.IsNullOrWhiteSpace(raw.Title))
                {
                    continue;
                }

                var eventDate = TryParseDate(raw.EventDate);
                var nextDueDate = TryParseDate(raw.NextDueDate);

                if (eventDate.HasValue && nextDueDate.HasValue && nextDueDate.Value < eventDate.Value)
                {
                    nextDueDate = null;
                }

                items.Add(new OcrRawExtractedItem(
                    raw.RecordTypeCode ?? string.Empty,
                    raw.Title.Trim(),
                    eventDate,
                    nextDueDate,
                    raw.ClinicName,
                    raw.VeterinarianName,
                    raw.Notes,
                    raw.Confidence,
                    raw.LowConfidenceFields ?? new List<string>()));
            }

            return new OcrRawExtractionResult(parsed.Warnings ?? new List<string>(), items);
        }
        catch (JsonException ex)
        {
            _logger.LogError(ex, "Failed to parse Gemini OCR JSON response.");
            throw new AppException(
                ApiMessageHelper.Ocr.ServiceUnavailable,
                502,
                ApiErrorCodeHelper.OcrServiceUnavailable);
        }
    }

    private static string StripMarkdownCodeFence(string input)
    {
        if (!input.StartsWith("```", StringComparison.Ordinal))
        {
            return input;
        }

        var firstNewline = input.IndexOf('\n');
        var lastFence = input.LastIndexOf("```", StringComparison.Ordinal);
        if (firstNewline >= 0 && lastFence > firstNewline)
        {
            return input.Substring(firstNewline + 1, lastFence - firstNewline - 1).Trim();
        }

        return input;
    }

    private static DateOnly? TryParseDate(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
        {
            return null;
        }

        var trimmed = value.Trim();
        string[] formats = ["yyyy-MM-dd", "dd/MM/yyyy", "d/M/yyyy", "dd-MM-yyyy", "d-M-yyyy", "yyyy/MM/dd"];

        if (DateOnly.TryParseExact(trimmed, formats, CultureInfo.InvariantCulture, DateTimeStyles.None, out var exact))
        {
            return exact;
        }

        return DateOnly.TryParse(trimmed, CultureInfo.InvariantCulture, DateTimeStyles.None, out var fallback)
            ? fallback
            : null;
    }

    private sealed class GeminiStructuredOutput
    {
        public List<string>? Warnings { get; set; }
        public List<GeminiExtractedItem>? Items { get; set; }
    }

    private sealed class GeminiExtractedItem
    {
        public string? RecordTypeCode { get; set; }
        public string? Title { get; set; }
        public string? EventDate { get; set; }
        public string? NextDueDate { get; set; }
        public string? ClinicName { get; set; }
        public string? VeterinarianName { get; set; }
        public string? Notes { get; set; }
        public double Confidence { get; set; }
        public List<string>? LowConfidenceFields { get; set; }
    }
}
