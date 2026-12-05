using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Domain.Exceptions;

public class AppException : Exception
{
    public int StatusCode { get; }
    public string ErrorCode { get; }

    public AppException(string message, int statusCode = 400, string? errorCode = null) : base(message)
    {
        StatusCode = statusCode;
        ErrorCode = errorCode ?? ApiErrorCodeHelper.ResolveByStatusCode(statusCode);
    }
}

public class BadRequestException : AppException
{
    public BadRequestException(string message, string? errorCode = null)
        : base(message, 400, errorCode ?? ApiErrorCodeHelper.BadRequest) { }
}

public class UnauthorizedException : AppException
{
    public UnauthorizedException(string message, string? errorCode = null)
        : base(message, 401, errorCode ?? ApiErrorCodeHelper.Unauthorized) { }
}

public class ForbiddenException : AppException
{
    public ForbiddenException(string message, string? errorCode = null)
        : base(message, 403, errorCode ?? ApiErrorCodeHelper.Forbidden) { }
}

public class NotFoundException : AppException
{
    public NotFoundException(string message, string? errorCode = null)
        : base(message, 404, errorCode ?? ApiErrorCodeHelper.NotFound) { }
}

public class ConflictException : AppException
{
    public ConflictException(string message, string? errorCode = null)
        : base(message, 409, errorCode ?? ApiErrorCodeHelper.Conflict) { }
}
