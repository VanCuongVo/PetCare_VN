using System.Text.Encodings.Web;
using System.Text.Json;
using PetCareVN_BE.Application.Common.Models;

namespace PetCareVN_BE.API.Extensions;

public static class StatusCodeResponseExtensions
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping
    };

    public static IApplicationBuilder UseApiResponseStatusCodePages(this IApplicationBuilder app)
    {
        return app.UseStatusCodePages(async statusCodeContext =>
        {
            var response = statusCodeContext.HttpContext.Response;

            if (response.HasStarted)
            {
                return;
            }

            response.ContentType = "application/json";
            var payload = ApiResponse.FromStatusCode(response.StatusCode);
            await response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
        });
    }
}
