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
