using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.FileProviders;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.API.Middlewares;
using PetCareVN_BE.Application;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddApplication();
builder.Services.AddInfrastructure(builder.Configuration);

builder.Services.AddControllers()
    .AddJsonOptions(options =>
    {
        options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter());
    })
    .ConfigureApiBehaviorOptions(options =>
    {
        options.SuppressMapClientErrors = true;
        options.InvalidModelStateResponseFactory = context =>
        {
            var errors = context.ModelState
                .Where(e => e.Value?.Errors.Count > 0)
                .ToDictionary(
                    kvp => kvp.Key,
                    kvp => kvp.Value!.Errors
                        .Select(err => string.IsNullOrWhiteSpace(err.ErrorMessage)
                            ? ApiMessageHelper.Common.InvalidValue
                            : err.ErrorMessage)
                        .ToArray());

            var response = ApiResponse.Fail(
                ApiMessageHelper.Common.InvalidInput,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError,
                errors);
            return new BadRequestObjectResult(response);
        };
    });

builder.Services.AddSwaggerWithJwt();

builder.Services.AddCors(options =>
{
    options.AddPolicy("MobileCors", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});

var app = builder.Build();

var wwwrootPath = Path.Combine(app.Environment.ContentRootPath, "wwwroot");
Directory.CreateDirectory(wwwrootPath);

app.UseCors("MobileCors");
app.UseStaticFiles(new StaticFileOptions
{
    FileProvider = new PhysicalFileProvider(wwwrootPath)
});
app.UseMiddleware<ExceptionHandlingMiddleware>();
app.UseApiResponseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/swagger/v1/swagger.json", "PetCareVN API v1");
    });
}
else
{
    app.UseHttpsRedirection();
}

app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();

app.Run();
