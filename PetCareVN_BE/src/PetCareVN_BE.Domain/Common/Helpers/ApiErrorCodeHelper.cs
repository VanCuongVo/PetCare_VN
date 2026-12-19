namespace PetCareVN_BE.Domain.Common.Helpers;

public static class ApiErrorCodeHelper
{
    public const string BadRequest = "BAD_REQUEST";
    public const string ValidationError = "VALIDATION_ERROR";
    public const string Unauthorized = "UNAUTHORIZED";
    public const string TokenRevoked = "TOKEN_REVOKED";
    public const string Forbidden = "FORBIDDEN";
    public const string NotFound = "NOT_FOUND";
    public const string MethodNotAllowed = "METHOD_NOT_ALLOWED";
    public const string Conflict = "CONFLICT";
    public const string UnsupportedMediaType = "UNSUPPORTED_MEDIA_TYPE";
    public const string UnprocessableEntity = "UNPROCESSABLE_ENTITY";
    public const string TooManyRequests = "TOO_MANY_REQUESTS";
    public const string RequestCancelled = "REQUEST_CANCELLED";
    public const string InternalServerError = "INTERNAL_SERVER_ERROR";
    public const string HttpError = "HTTP_ERROR";
    public const string AppError = "APP_ERROR";

    // Catalog, Pet & File errors
    public const string SpeciesNotFound = "SPECIES_NOT_FOUND";
    public const string BreedNotFound = "BREED_NOT_FOUND";
    public const string MedicalRecordTypeNotFound = "MEDICAL_RECORD_TYPE_NOT_FOUND";
    public const string CatalogInUse = "CATALOG_IN_USE";
    public const string PetNotFound = "PET_NOT_FOUND";
    public const string MedicalRecordNotFound = "MEDICAL_RECORD_NOT_FOUND";
    public const string ShareProfileNotFound = "SHARE_PROFILE_NOT_FOUND";
    public const string InvalidFileType = "INVALID_FILE_TYPE";
    public const string FileTooLarge = "FILE_TOO_LARGE";
    public const string OcrNoDataDetected = "OCR_NO_DATA_DETECTED";
    public const string OcrInvalidDocumentType = "OCR_INVALID_DOCUMENT_TYPE";
    public const string OcrServiceUnavailable = "OCR_SERVICE_UNAVAILABLE";
    public const string SymptomTextTooShort = "SYMPTOM_TEXT_TOO_SHORT";
    public const string TriageIrrelevantImage = "TRIAGE_IRRELEVANT_IMAGE";
    public const string TriageQuotaExceeded = "TRIAGE_QUOTA_EXCEEDED";
    public const string TriageAiUnavailable = "TRIAGE_AI_UNAVAILABLE";
    public const string RateLimitExceeded = "RATE_LIMIT_EXCEEDED";

    public static string ResolveByStatusCode(int statusCode) => statusCode switch
    {
        400 => BadRequest,
        401 => Unauthorized,
        403 => Forbidden,
        404 => NotFound,
        405 => MethodNotAllowed,
        409 => Conflict,
        415 => UnsupportedMediaType,
        422 => UnprocessableEntity,
        429 => TooManyRequests,
        499 => RequestCancelled,
        >= 500 => InternalServerError,
        _ => HttpError
    };
}
