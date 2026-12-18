using System.Security.Cryptography;
using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.PublicProfile.Requests;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class PetShareService : IPetShareService
{
    private const int PublicRateLimitPerMinute = 60;
    private static readonly TimeSpan PublicProfileCacheTtl = TimeSpan.FromMinutes(5);

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICacheService _cacheService;
    private readonly IRateLimitService _rateLimitService;

    public PetShareService(
        IUnitOfWork unitOfWork,
        ICacheService cacheService,
        IRateLimitService rateLimitService)
    {
        _unitOfWork = unitOfWork;
        _cacheService = cacheService;
        _rateLimitService = rateLimitService;
    }

    private static string BuildPublicCacheKey(string shareToken) => $"pet:public:{shareToken}";

    public async Task<ApiResponse<PetShareProfileResponse>> GetShareProfileAsync(
        Guid userId,
        Guid petId,
        string baseUrl,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetShareProfileResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var shareProfile = await _unitOfWork.PetShareProfiles.GetByPetIdAsync(petId, ct);
        if (shareProfile is null)
        {
            return ApiResponse<PetShareProfileResponse>.Ok(
                new PetShareProfileResponse
                {
                    PetId = petId,
                    ShareToken = null,
                    ShareUrl = null,
                    Status = ShareProfileStatus.Disabled,
                    ShowOwnerName = true,
                    ShowOwnerPhone = false,
                    ShowCheckupHistory = false,
                    ViewCount = 0
                },
                ApiMessageHelper.ShareProfile.GetSuccess);
        }

        return ApiResponse<PetShareProfileResponse>.Ok(
            shareProfile.ToResponse(baseUrl),
            ApiMessageHelper.ShareProfile.GetSuccess);
    }

    public async Task<ApiResponse<PetShareProfileResponse>> UpsertShareProfileAsync(
        Guid userId,
        Guid petId,
        UpdatePetShareProfileRequest request,
        string baseUrl,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetShareProfileResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var shareProfile = await _unitOfWork.PetShareProfiles.GetByPetIdAsync(petId, ct);
        var now = DateTime.UtcNow;

        if (shareProfile is null)
        {
            shareProfile = new PetShareProfile
            {
                PetId = petId,
                ShareToken = GenerateShareToken(),
                Status = request.Status,
                ShowOwnerName = request.ShowOwnerName,
                ShowOwnerPhone = request.ShowOwnerPhone,
                ShowCheckupHistory = request.ShowCheckupHistory,
                CreatedAt = now,
                UpdatedAt = now
            };

            await _unitOfWork.PetShareProfiles.AddAsync(shareProfile, ct);
        }
        else
        {
            shareProfile.Status = request.Status;
            shareProfile.ShowOwnerName = request.ShowOwnerName;
            shareProfile.ShowOwnerPhone = request.ShowOwnerPhone;
            shareProfile.ShowCheckupHistory = request.ShowCheckupHistory;
            shareProfile.UpdatedAt = now;

            _unitOfWork.PetShareProfiles.Update(shareProfile);
        }

        await _unitOfWork.SaveChangesAsync(ct);
        await _cacheService.RemoveAsync(BuildPublicCacheKey(shareProfile.ShareToken), ct);

        return ApiResponse<PetShareProfileResponse>.Ok(
            shareProfile.ToResponse(baseUrl),
            ApiMessageHelper.ShareProfile.UpdateSuccess);
    }

    public async Task<ApiResponse<PetShareProfileResponse>> RegenerateShareTokenAsync(
        Guid userId,
        Guid petId,
        string baseUrl,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetShareProfileResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var shareProfile = await _unitOfWork.PetShareProfiles.GetByPetIdAsync(petId, ct);
        var now = DateTime.UtcNow;
        string? oldToken = null;

        if (shareProfile is null)
        {
            shareProfile = new PetShareProfile
            {
                PetId = petId,
                ShareToken = GenerateShareToken(),
                Status = ShareProfileStatus.Active,
                ShowOwnerName = true,
                ShowOwnerPhone = false,
                ShowCheckupHistory = false,
                CreatedAt = now,
                UpdatedAt = now
            };

            await _unitOfWork.PetShareProfiles.AddAsync(shareProfile, ct);
        }
        else
        {
            oldToken = shareProfile.ShareToken;
            shareProfile.ShareToken = GenerateShareToken();
            shareProfile.UpdatedAt = now;
            _unitOfWork.PetShareProfiles.Update(shareProfile);
        }

        await _unitOfWork.SaveChangesAsync(ct);

        if (!string.IsNullOrWhiteSpace(oldToken))
        {
            await _cacheService.RemoveAsync(BuildPublicCacheKey(oldToken), ct);
        }

        await _cacheService.RemoveAsync(BuildPublicCacheKey(shareProfile.ShareToken), ct);

        return ApiResponse<PetShareProfileResponse>.Ok(
            shareProfile.ToResponse(baseUrl),
            ApiMessageHelper.ShareProfile.RegenerateSuccess);
    }

    public async Task<ApiResponse<PublicPetProfileResponse>> GetPublicProfileAsync(
        string shareToken,
        string? clientIp,
        CancellationToken ct = default)
    {
        var normalizedToken = shareToken?.Trim();
        if (string.IsNullOrWhiteSpace(normalizedToken))
        {
            return ApiResponse<PublicPetProfileResponse>.Fail(
                ApiMessageHelper.ShareProfile.NotFound,
                404,
                ApiErrorCodeHelper.ShareProfileNotFound);
        }

        var ipKey = string.IsNullOrWhiteSpace(clientIp) ? "unknown" : clientIp.Trim();
        var allowed = await _rateLimitService.IsAllowedAsync(
            $"ratelimit:public-qr:{ipKey}",
            PublicRateLimitPerMinute,
            TimeSpan.FromMinutes(1),
            ct);

        if (!allowed)
        {
            return ApiResponse<PublicPetProfileResponse>.Fail(
                ApiMessageHelper.ShareProfile.PublicRateLimitExceeded,
                429,
                ApiErrorCodeHelper.RateLimitExceeded);
        }

        var cacheKey = BuildPublicCacheKey(normalizedToken);
        var cached = await _cacheService.GetAsync<PublicPetProfileResponse>(cacheKey, ct);
        if (cached is not null)
        {
            return ApiResponse<PublicPetProfileResponse>.Ok(cached, ApiMessageHelper.ShareProfile.GetPublicSuccess);
        }

        var shareProfile = await _unitOfWork.PetShareProfiles.GetActiveByShareTokenWithPetAsync(normalizedToken, ct);
        if (shareProfile is null || shareProfile.Pet.Status == PetStatus.Deleted)
        {
            return ApiResponse<PublicPetProfileResponse>.Fail(
                ApiMessageHelper.ShareProfile.NotFound,
                404,
                ApiErrorCodeHelper.ShareProfileNotFound);
        }

        var records = await _unitOfWork.MedicalRecords.GetActiveByPetIdWithTypesAsync(shareProfile.PetId, ct);

        shareProfile.ViewCount += 1;
        shareProfile.LastViewedAt = DateTime.UtcNow;
        _unitOfWork.PetShareProfiles.Update(shareProfile);
        await _unitOfWork.SaveChangesAsync(ct);

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var pet = shareProfile.Pet;

        var vaccinations = new List<PublicMedicalItemResponse>();
        var dewormings = new List<PublicMedicalItemResponse>();
        var checkups = new List<PublicMedicalItemResponse>();

        foreach (var record in records)
        {
            var code = record.RecordType.Code;
            var item = new PublicMedicalItemResponse
            {
                RecordTypeCode = code,
                RecordTypeName = record.RecordType.Name,
                RecordTypeColorHex = record.RecordType.ColorHex,
                Title = record.Title,
                EventDate = record.EventDate,
                NextDueDate = record.NextDueDate,
                ClinicName = record.ClinicName,
                IsUpToDate = record.NextDueDate.HasValue ? record.NextDueDate.Value >= today : null
            };

            if (string.Equals(code, "VACCINATION", StringComparison.OrdinalIgnoreCase))
            {
                vaccinations.Add(item);
            }
            else if (string.Equals(code, "DEWORMING", StringComparison.OrdinalIgnoreCase))
            {
                dewormings.Add(item);
            }
            else if (shareProfile.ShowCheckupHistory)
            {
                checkups.Add(item);
            }
        }

        PublicEmergencyContactResponse? emergencyContact = null;
        if (shareProfile.ShowOwnerName || shareProfile.ShowOwnerPhone)
        {
            emergencyContact = new PublicEmergencyContactResponse
            {
                OwnerName = shareProfile.ShowOwnerName ? pet.User.FullName : null,
                OwnerPhone = shareProfile.ShowOwnerPhone ? pet.User.PhoneNumber : null
            };
        }

        var publicResponse = new PublicPetProfileResponse
        {
            Pet = new PublicPetInfoResponse
            {
                Name = pet.Name,
                SpeciesCode = pet.Breed.Species.Code,
                SpeciesName = pet.Breed.Species.Name,
                BreedName = pet.Breed.Name,
                CustomBreedName = pet.CustomBreedName,
                Gender = pet.Gender,
                DateOfBirth = pet.DateOfBirth,
                IsBirthDateEstimated = pet.IsBirthDateEstimated,
                WeightKg = pet.WeightKg,
                IsNeutered = pet.IsNeutered,
                Allergies = pet.Allergies,
                MedicalConditions = pet.MedicalConditions,
                AvatarUrl = pet.AvatarUrl,
                Status = pet.Status
            },
            EmergencyContact = emergencyContact,
            Vaccinations = vaccinations,
            Dewormings = dewormings,
            Checkups = checkups,
            GeneratedAt = DateTime.UtcNow
        };

        await _cacheService.SetAsync(cacheKey, publicResponse, PublicProfileCacheTtl, ct);

        return ApiResponse<PublicPetProfileResponse>.Ok(publicResponse, ApiMessageHelper.ShareProfile.GetPublicSuccess);
    }

    public async Task InvalidatePublicCacheByPetIdAsync(Guid petId, CancellationToken ct = default)
    {
        var shareProfile = await _unitOfWork.PetShareProfiles.GetByPetIdAsync(petId, ct);
        if (shareProfile is not null && !string.IsNullOrWhiteSpace(shareProfile.ShareToken))
        {
            await _cacheService.RemoveAsync(BuildPublicCacheKey(shareProfile.ShareToken), ct);
        }
    }

    private static string GenerateShareToken()
    {
        var bytes = RandomNumberGenerator.GetBytes(24); // 192-bit cryptographically secure token
        return Convert.ToBase64String(bytes)
            .Replace('+', '-')
            .Replace('/', '_')
            .TrimEnd('=');
    }
}
