using System.Diagnostics;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.Infrastructure.ExternalServices;

public class GeminiSymptomTriageService : ISymptomTriageAiService
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNameCaseInsensitive = true,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    private readonly HttpClient _httpClient;
    private readonly GeminiSettings _settings;
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<GeminiSymptomTriageService> _logger;

    public GeminiSymptomTriageService(
        HttpClient httpClient,
        IOptions<GeminiSettings> options,
        IServiceScopeFactory scopeFactory,
        ILogger<GeminiSymptomTriageService> logger)
    {
        _httpClient = httpClient;
        _settings = options.Value;
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    public async Task<SymptomTriageAiResult> AnalyzeAsync(
        SymptomTriagePetContext petContext,
        string symptomsText,
        byte[]? imageBytes,
        string? imageMimeType,
        string model,
        string? overrideApiKey,
        double temperature,
        int timeoutSeconds,
        string? customPromptNotes,
        CancellationToken ct = default)
    {
        string? apiKey = overrideApiKey?.Trim();
        if (string.IsNullOrWhiteSpace(apiKey))
        {
            try
            {
                using var scope = _scopeFactory.CreateScope();
                var uow = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
                var activeOcr = await uow.OcrConfigurations.FirstOrDefaultAsync(x => x.IsActive, ct);
                apiKey = activeOcr?.ApiKey?.Trim();
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Could not load fallback API key from OcrConfigurations.");
            }
        }

        if (string.IsNullOrWhiteSpace(apiKey))
        {
            apiKey = _settings.ApiKey?.Trim();
        }

        if (string.IsNullOrWhiteSpace(apiKey))
        {
            throw new AppException(
                "Dịch vụ AI sàng lọc chưa được cấu hình API key.",
                503,
                ApiErrorCodeHelper.TriageAiUnavailable);
        }

        var resolvedModel = string.IsNullOrWhiteSpace(model) ? "gemini-3.5-flash-lite" : model.Trim();
        var prompt = BuildPrompt(petContext, symptomsText, imageBytes is not null, customPromptNotes);

        var parts = new List<object>();
        if (imageBytes is not null && !string.IsNullOrWhiteSpace(imageMimeType))
        {
            parts.Add(new
            {
                inline_data = new
                {
                    mime_type = imageMimeType,
                    data = Convert.ToBase64String(imageBytes)
                }
            });
        }
        parts.Add(new { text = prompt });

        var payload = new
        {
            contents = new[] { new { role = "user", parts } },
            generationConfig = new
            {
                temperature,
                responseMimeType = "application/json",
                responseSchema = new
                {
                    type = "OBJECT",
                    properties = new
                    {
                        isRelevantImage = new { type = "BOOLEAN" },
                        rejectReason = new { type = "STRING", nullable = true },
                        riskLevel = new { type = "STRING", @enum = new[] { "GREEN", "YELLOW", "RED" } },
                        summary = new { type = "STRING" },
                        possibleCauses = new { type = "ARRAY", items = new { type = "STRING" } },
                        homeCareTips = new { type = "ARRAY", items = new { type = "STRING" } },
                        redFlags = new { type = "ARRAY", items = new { type = "STRING" } },
                        confidence = new { type = "NUMBER" }
                    },
                    required = new[]
                    {
                        "isRelevantImage", "riskLevel", "summary",
                        "possibleCauses", "homeCareTips", "redFlags", "confidence"
                    }
                }
            }
        };

        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            $"v1beta/models/{resolvedModel}:generateContent");
        request.Headers.Add("x-goog-api-key", apiKey);
        request.Content = new StringContent(JsonSerializer.Serialize(payload, JsonOptions), Encoding.UTF8, "application/json");

        using var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeoutCts.CancelAfter(TimeSpan.FromSeconds(Math.Clamp(timeoutSeconds, 10, 120)));

        var sw = Stopwatch.StartNew();
        HttpResponseMessage response;
        try
        {
            response = await _httpClient.SendAsync(request, timeoutCts.Token);
        }
        catch (OperationCanceledException) when (!ct.IsCancellationRequested)
        {
            throw new AppException(
                "AI phản hồi quá thời gian chờ. Lượt miễn phí của bạn không bị trừ.",
                503,
                ApiErrorCodeHelper.TriageAiUnavailable);
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex, "Network error calling Gemini Triage API.");
            throw new AppException(
                "Không thể kết nối dịch vụ AI. Lượt miễn phí của bạn không bị trừ.",
                503,
                ApiErrorCodeHelper.TriageAiUnavailable);
        }

        using (response)
        {
            var body = await response.Content.ReadAsStringAsync(ct);
            sw.Stop();

            if (!response.IsSuccessStatusCode)
            {
                _logger.LogError("Gemini Triage API HTTP {Status}: {Body}", (int)response.StatusCode, body);
                throw new AppException(
                    "Dịch vụ AI hiện tạm gián đoạn. Lượt miễn phí của bạn không bị trừ.",
                    503,
                    ApiErrorCodeHelper.TriageAiUnavailable);
            }

            return ParseResponse(body, resolvedModel, (int)sw.ElapsedMilliseconds);
        }
    }

    private static string BuildPrompt(
        SymptomTriagePetContext pet,
        string symptomsText,
        bool hasImage,
        string? customNotes)
    {
        var extra = string.IsNullOrWhiteSpace(customNotes)
            ? string.Empty
            : $"\n5. Hướng dẫn bổ sung từ Quản trị viên: {customNotes.Trim()}";

        var imageInstruction = hasImage
            ? "1. Kiểm tra ảnh đính kèm: nếu ảnh KHÔNG liên quan đến thú cưng/da/vết thương/biểu hiện bệnh (vd: selfie người, phong cảnh, meme, hóa đơn), đặt isRelevantImage = false và ghi rõ lý do tiếng Việt vào rejectReason."
            : "1. Không có ảnh đính kèm, đặt isRelevantImage = true và rejectReason = null.";

        var toxicityBlock = string.IsNullOrWhiteSpace(pet.MatchedToxicityKnowledge)
            ? "Không có mục trùng khớp trong Knowledge Base."
            : pet.MatchedToxicityKnowledge;

        return $"""
            Bạn là trợ lý AI sàng lọc triệu chứng sơ bộ cho thú cưng tại Việt Nam.
            Thông tin thú cưng:
            - Loài: {pet.SpeciesName} | Giống: {pet.BreedName} | Giới tính: {pet.Gender}
            - Tuổi: {pet.AgeSummary} | Cân nặng: {(pet.WeightKg.HasValue ? $"{pet.WeightKg:0.#} kg" : "Chưa rõ")} | Triệt sản: {(pet.IsNeutered ? "Có" : "Chưa/Không rõ")}
            - Dị ứng: {pet.Allergies ?? "Không ghi nhận"} | Bệnh nền: {pet.MedicalConditions ?? "Không ghi nhận"}
            - Tiêm phòng / Tẩy giun gần nhất: {pet.RecentMedicalSummary ?? "Chưa có dữ liệu"}

            THÔNG TIN CHUẨN TỪ HỆ THỐNG (ADMIN KNOWLEDGE BASE — BẮT BUỘC ƯU TIÊN THAM CHIẾU):
            {toxicityBlock}

            Mô tả triệu chứng / câu hỏi từ chủ nuôi:
            "{symptomsText}"

            Yêu cầu bắt buộc:
            {imageInstruction}
            2. Nếu có dữ liệu trong phần ADMIN KNOWLEDGE BASE ở trên, phải bám sát mức độ rủi ro đúng loài của bé và các bước xử trí ban đầu đã cung cấp (không tự bịa).
            3. Đánh giá đúng 1 trong 3 mức độ rủi ro (khi phân vân giữa 2 mức, ưu tiên mức cao hơn để bảo vệ an toàn thú cưng):
               - GREEN: Triệu chứng nhẹ, chưa thấy dấu hiệu nguy hiểm; có thể theo dõi tại nhà 24-48h.
               - YELLOW: Nên đưa thú cưng đi khám bác sĩ thú y trong vòng 24 giờ.
               - RED: Dấu hiệu cấp cứu nguy hiểm, cần đưa đi bác sĩ thú y ngay lập tức.
            4. Tuyệt đối KHÔNG kê đơn thuốc cụ thể, KHÔNG gợi ý thuốc của người (Paracetamol, Ibuprofen...) và KHÔNG đưa liều lượng thuốc.
            5. Trả lời hoàn toàn bằng tiếng Việt ngắn gọn, rõ ràng, dễ hành động (2–4 gạch đầu dòng mỗi mảng).{extra}
            """;
    }

    private SymptomTriageAiResult ParseResponse(string responseBody, string modelUsed, int latencyMs)
    {
        try
        {
            using var doc = JsonDocument.Parse(responseBody);
            var text = doc.RootElement
                .GetProperty("candidates")[0]
                .GetProperty("content")
                .GetProperty("parts")[0]
                .GetProperty("text")
                .GetString() ?? "{}";

            var parsed = JsonSerializer.Deserialize<GeminiTriageJson>(text.Trim(), JsonOptions);
            if (parsed is null)
                throw new JsonException("Empty parsed object");

            var level = (parsed.RiskLevel ?? "YELLOW").Trim().ToUpperInvariant();
            if (level is not ("GREEN" or "YELLOW" or "RED")) level = "YELLOW";

            return new SymptomTriageAiResult(
                parsed.IsRelevantImage ?? true,
                parsed.RejectReason,
                level,
                string.IsNullOrWhiteSpace(parsed.Summary) ? "Cần theo dõi sát biểu hiện của thú cưng." : parsed.Summary.Trim(),
                parsed.PossibleCauses ?? new List<string>(),
                parsed.HomeCareTips ?? new List<string>(),
                parsed.RedFlags ?? new List<string>(),
                Math.Clamp(parsed.Confidence, 0.0, 1.0),
                modelUsed,
                latencyMs);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to parse Gemini Triage JSON response.");
            throw new AppException(
                "Không thể đọc kết quả phân tích từ AI. Lượt miễn phí của bạn không bị trừ.",
                503,
                ApiErrorCodeHelper.TriageAiUnavailable);
        }
    }

    private sealed class GeminiTriageJson
    {
        public bool? IsRelevantImage { get; set; }
        public string? RejectReason { get; set; }
        public string? RiskLevel { get; set; }
        public string? Summary { get; set; }
        public List<string>? PossibleCauses { get; set; }
        public List<string>? HomeCareTips { get; set; }
        public List<string>? RedFlags { get; set; }
        public double Confidence { get; set; }
    }
}
