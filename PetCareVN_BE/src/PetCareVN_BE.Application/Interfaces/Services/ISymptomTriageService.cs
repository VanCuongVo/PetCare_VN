using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.SymptomTriage;

namespace PetCareVN_BE.Application.Interfaces.Services;

public sealed record SymptomTriagePetContext(
    string SpeciesName,
    string BreedName,
    string Gender,
    string AgeSummary,
    double? WeightKg,
    bool IsNeutered,
    string? Allergies,
    string? MedicalConditions,
    string? RecentMedicalSummary,
    string? MatchedToxicityKnowledge = null);

public sealed record SymptomTriageAiResult(
    bool IsRelevantImage,
    string? RejectReason,
    string RiskLevel,
    string Summary,
    List<string> PossibleCauses,
    List<string> HomeCareTips,
    List<string> RedFlags,
    double Confidence,
    string ModelUsed,
    int LatencyMs);

public interface ISymptomTriageAiService
{
    Task<SymptomTriageAiResult> AnalyzeAsync(
        SymptomTriagePetContext petContext,
        string symptomsText,
        byte[]? imageBytes,
        string? imageMimeType,
        string model,
        string? overrideApiKey,
        double temperature,
        int timeoutSeconds,
        string? customPromptNotes,
        CancellationToken ct = default);
}

public interface ISymptomTriageService
{
    Task<ApiResponse<SymptomTriageQuotaResponse>> GetQuotaAsync(Guid userId, CancellationToken ct = default);
    Task<ApiResponse<SymptomTriageResponse>> AnalyzePetSymptomsAsync(
        Guid userId,
        Guid petId,
        string symptomsText,
        Stream? imageStream,
        string? imageFileName,
        string? imageContentType,
        CancellationToken ct = default);
    Task<ApiResponse<List<SymptomTriageResponse>>> GetHistoryAsync(Guid userId, Guid petId, CancellationToken ct = default);
    Task<ApiResponse<List<SymptomTriageConfigResponse>>> AdminGetConfigsAsync(CancellationToken ct = default);
    Task<ApiResponse<SymptomTriageConfigResponse>> AdminUpdateConfigAsync(Guid id, UpdateSymptomTriageConfigRequest request, CancellationToken ct = default);
}
