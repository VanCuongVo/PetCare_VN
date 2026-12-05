using System.Text.Encodings.Web;
using System.Text.Json;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Exceptions;

namespace PetCareVN_BE.API.Middlewares;

public class ExceptionHandlingMiddleware
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping
    };

    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionHandlingMiddleware> _logger;

    public ExceptionHandlingMiddleware(RequestDelegate next, ILogger<ExceptionHandlingMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (AppException ex)
        {
            _logger.LogWarning(ex, "Handled application exception ({StatusCode}): {Message}", ex.StatusCode, ex.Message);
            await WriteResponseAsync(
                context,
                ex.StatusCode,
                ApiResponse.Fail(ex.Message, ex.StatusCode, ex.ErrorCode));
        }
        catch (BadHttpRequestException ex)
        {
            _logger.LogWarning(ex, "Bad HTTP request: {Message}", ex.Message);
            await WriteResponseAsync(
                context,
                StatusCodes.Status400BadRequest,
                ApiResponse.Fail(
                    ApiMessageHelper.Common.BadJsonRequest,
                    StatusCodes.Status400BadRequest,
                    ApiErrorCodeHelper.BadRequest));
        }
        catch (OperationCanceledException) when (context.RequestAborted.IsCancellationRequested)
        {
            _logger.LogInformation("Request was cancelled by client.");
            if (!context.Response.HasStarted)
            {
                await WriteResponseAsync(
                    context,
                    499,
                    ApiResponse.FromStatusCode(499));
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled exception occurred.");
            await WriteResponseAsync(
                context,
                StatusCodes.Status500InternalServerError,
                ApiResponse.FromStatusCode(StatusCodes.Status500InternalServerError));
        }
    }

    private static async Task WriteResponseAsync(HttpContext context, int statusCode, ApiResponse payload)
    {
        if (context.Response.HasStarted)
        {
            return;
        }

        context.Response.Clear();
        context.Response.ContentType = "application/json";
        context.Response.StatusCode = statusCode;
        var json = JsonSerializer.Serialize(payload, JsonOptions);
        await context.Response.WriteAsync(json);
    }
}
