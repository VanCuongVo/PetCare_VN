using Microsoft.Extensions.DependencyInjection;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Application.Services;

namespace PetCareVN_BE.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddScoped<ITokenSessionService, TokenSessionService>();
        services.AddScoped<IOtpService, OtpService>();
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IPetCatalogService, PetCatalogService>();
        services.AddScoped<IMedicalRecordTypeService, MedicalRecordTypeService>();
        services.AddScoped<IPetShareService, PetShareService>();
        services.AddScoped<IPetService, PetService>();
        services.AddScoped<IMedicalRecordService, MedicalRecordService>();
        services.AddScoped<IOcrConfigurationService, OcrConfigurationService>();
        services.AddScoped<IOcrDocumentCategoryService, OcrDocumentCategoryService>();
        services.AddScoped<IToxicityService, ToxicityService>();
        services.AddScoped<ISymptomTriageService, SymptomTriageService>();
        services.AddScoped<IAiPackageService, AiPackageService>();
        return services;
    }
}
