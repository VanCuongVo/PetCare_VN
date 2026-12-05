using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.Application.Common.Models;

public class ApiResponse<T>
{
    public bool Success { get; set; }
    public int StatusCode { get; set; }
    public string? ErrorCode { get; set; }
    public string Message { get; set; } = string.Empty;
    public T? Data { get; set; }
    public IDictionary<string, string[]>? Errors { get; set; }
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;

    public static ApiResponse<T> Ok(T data, string message = ApiMessageHelper.Common.Success, int statusCode = 200) =>
        new()
        {
            Success = true,
            StatusCode = statusCode,
            Message = message,
            Data = data,
            Timestamp = DateTime.UtcNow
        };

    public static ApiResponse<T> Created(T data, string message = ApiMessageHelper.Common.Created) =>
        Ok(data, message, 201);

    public static ApiResponse<T> Fail(
        string message,
        int statusCode = 400,
        string? errorCode = null,
        IDictionary<string, string[]>? errors = null) =>
        new()
        {
            Success = false,
            StatusCode = statusCode,
            ErrorCode = errorCode ?? ApiErrorCodeHelper.ResolveByStatusCode(statusCode),
            Message = message,
            Errors = errors,
            Timestamp = DateTime.UtcNow
        };
}

public class ApiResponse : ApiResponse<object?>
{
    public static ApiResponse Ok(string message = ApiMessageHelper.Common.Success, int statusCode = 200) =>
        new()
        {
            Success = true,
            StatusCode = statusCode,
            Message = message,
            Data = null,
            Timestamp = DateTime.UtcNow
        };

    public static new ApiResponse Fail(
        string message,
        int statusCode = 400,
        string? errorCode = null,
        IDictionary<string, string[]>? errors = null) =>
        new()
        {
            Success = false,
            StatusCode = statusCode,
            ErrorCode = errorCode ?? ApiErrorCodeHelper.ResolveByStatusCode(statusCode),
            Message = message,
            Data = null,
            Errors = errors,
            Timestamp = DateTime.UtcNow
        };

    public static ApiResponse FromStatusCode(int statusCode, IDictionary<string, string[]>? errors = null)
    {
        var (message, errorCode) = ApiMessageHelper.ResolveByStatusCode(statusCode);
        return Fail(message, statusCode, errorCode, errors);
    }
}
