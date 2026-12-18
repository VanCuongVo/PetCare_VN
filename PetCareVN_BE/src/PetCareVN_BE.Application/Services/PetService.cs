using PetCareVN_BE.Application.Common.Mappings;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.Pets.Requests;
using PetCareVN_BE.Application.DTOs.Pets.Responses;
using PetCareVN_BE.Application.Interfaces.Repositories;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;
using PetCareVN_BE.Domain.Entities;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.Application.Services;

public class PetService : IPetService
{
    private const string PetAvatarFolder = "pets/avatars";

    private readonly IUnitOfWork _unitOfWork;
    private readonly IFileStorageService _fileStorageService;
    private readonly IPetShareService _petShareService;

    public PetService(
        IUnitOfWork unitOfWork,
        IFileStorageService fileStorageService,
        IPetShareService petShareService)
    {
        _unitOfWork = unitOfWork;
        _fileStorageService = fileStorageService;
        _petShareService = petShareService;
    }

    public async Task<ApiResponse<List<PetSummaryResponse>>> GetMyPetsAsync(
        Guid userId,
        PetStatus? status = null,
        CancellationToken ct = default)
    {
        if (status == PetStatus.Deleted)
        {
            return ApiResponse<List<PetSummaryResponse>>.Ok(
                new List<PetSummaryResponse>(),
                ApiMessageHelper.Pet.GetPetsSuccess);
        }

        var pets = await _unitOfWork.Pets.GetByUserIdWithDetailsAsync(userId, status, ct);
        var result = pets.Select(p => p.ToSummaryResponse()).ToList();

        return ApiResponse<List<PetSummaryResponse>>.Ok(result, ApiMessageHelper.Pet.GetPetsSuccess);
    }

    public async Task<ApiResponse<PetDetailResponse>> GetMyPetByIdAsync(
        Guid userId,
        Guid petId,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetDetailResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        return ApiResponse<PetDetailResponse>.Ok(pet.ToDetailResponse(), ApiMessageHelper.Pet.GetPetDetailSuccess);
    }

    public async Task<ApiResponse<PetDetailResponse>> CreatePetAsync(
        Guid userId,
        CreatePetRequest request,
        CancellationToken ct = default)
    {
        var (birthDate, isEstimated, validationError) = ResolveBirthDate(request.DateOfBirth, request.EstimatedAgeMonths);
        if (validationError is not null)
        {
            return ApiResponse<PetDetailResponse>.Fail(validationError, 400, ApiErrorCodeHelper.ValidationError);
        }

        var breed = await _unitOfWork.PetBreeds.FirstOrDefaultAsync(
            b => b.Id == request.BreedId,
            ct,
            b => b.Species);

        if (breed is null || breed.Status != CatalogStatus.Active || breed.Species.Status != CatalogStatus.Active)
        {
            return ApiResponse<PetDetailResponse>.Fail(
                ApiMessageHelper.Catalog.BreedNotFound,
                404,
                ApiErrorCodeHelper.BreedNotFound);
        }

        var pet = new Pet
        {
            UserId = userId,
            BreedId = breed.Id,
            CustomBreedName = StringHelper.NormalizeNullable(request.CustomBreedName),
            Name = request.Name.Trim(),
            Gender = request.Gender,
            DateOfBirth = birthDate,
            IsBirthDateEstimated = isEstimated,
            WeightKg = request.WeightKg,
            IsNeutered = request.IsNeutered,
            Allergies = StringHelper.NormalizeNullable(request.Allergies),
            MedicalConditions = StringHelper.NormalizeNullable(request.MedicalConditions),
            Status = PetStatus.Active,
            CreatedAt = DateTime.UtcNow
        };

        await _unitOfWork.Pets.AddAsync(pet, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        pet.Breed = breed;
        return ApiResponse<PetDetailResponse>.Created(pet.ToDetailResponse(), ApiMessageHelper.Pet.CreatePetSuccess);
    }

    public async Task<ApiResponse<PetDetailResponse>> UpdatePetAsync(
        Guid userId,
        Guid petId,
        UpdatePetRequest request,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetDetailResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var (birthDate, isEstimated, validationError) = ResolveBirthDate(request.DateOfBirth, request.EstimatedAgeMonths);
        if (validationError is not null)
        {
            return ApiResponse<PetDetailResponse>.Fail(validationError, 400, ApiErrorCodeHelper.ValidationError);
        }

        if (request.BreedId != pet.BreedId)
        {
            var newBreed = await _unitOfWork.PetBreeds.FirstOrDefaultAsync(
                b => b.Id == request.BreedId,
                ct,
                b => b.Species);

            if (newBreed is null || newBreed.Status != CatalogStatus.Active || newBreed.Species.Status != CatalogStatus.Active)
            {
                return ApiResponse<PetDetailResponse>.Fail(
                    ApiMessageHelper.Catalog.BreedNotFound,
                    404,
                    ApiErrorCodeHelper.BreedNotFound);
            }

            pet.BreedId = newBreed.Id;
            pet.Breed = newBreed;
        }

        pet.Name = request.Name.Trim();
        pet.CustomBreedName = StringHelper.NormalizeNullable(request.CustomBreedName);
        pet.Gender = request.Gender;
        pet.DateOfBirth = birthDate;
        pet.IsBirthDateEstimated = isEstimated;
        pet.WeightKg = request.WeightKg;
        pet.IsNeutered = request.IsNeutered;
        pet.Allergies = StringHelper.NormalizeNullable(request.Allergies);
        pet.MedicalConditions = StringHelper.NormalizeNullable(request.MedicalConditions);
        pet.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.Pets.Update(pet);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse<PetDetailResponse>.Ok(pet.ToDetailResponse(), ApiMessageHelper.Pet.UpdatePetSuccess);
    }

    public async Task<ApiResponse<PetDetailResponse>> UpdatePetStatusAsync(
        Guid userId,
        Guid petId,
        UpdatePetStatusRequest request,
        CancellationToken ct = default)
    {
        if (request.Status == PetStatus.Deleted)
        {
            return ApiResponse<PetDetailResponse>.Fail(
                ApiMessageHelper.Validation.PetStatusTransitionInvalid,
                400,
                ApiErrorCodeHelper.BadRequest);
        }

        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetDetailResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        pet.Status = request.Status;
        pet.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.Pets.Update(pet);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse<PetDetailResponse>.Ok(pet.ToDetailResponse(), ApiMessageHelper.Pet.UpdatePetStatusSuccess);
    }

    public async Task<ApiResponse<PetAvatarResponse>> UploadPetAvatarAsync(
        Guid userId,
        Guid petId,
        Stream fileStream,
        string fileName,
        string contentType,
        CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse<PetAvatarResponse>.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var oldAvatarUrl = pet.AvatarUrl;
        var newAvatarUrl = await _fileStorageService.UploadImageAsync(
            fileStream,
            fileName,
            contentType,
            PetAvatarFolder,
            ct);

        pet.AvatarUrl = newAvatarUrl;
        pet.UpdatedAt = DateTime.UtcNow;

        _unitOfWork.Pets.Update(pet);
        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        if (!string.IsNullOrWhiteSpace(oldAvatarUrl))
        {
            await _fileStorageService.DeleteFileAsync(oldAvatarUrl, ct);
        }

        return ApiResponse<PetAvatarResponse>.Ok(
            new PetAvatarResponse { AvatarUrl = newAvatarUrl },
            ApiMessageHelper.Pet.UploadAvatarSuccess);
    }

    public async Task<ApiResponse> DeletePetAsync(Guid userId, Guid petId, CancellationToken ct = default)
    {
        var pet = await _unitOfWork.Pets.GetByIdWithDetailsAsync(petId, userId, ct);
        if (pet is null)
        {
            return ApiResponse.Fail(
                ApiMessageHelper.Pet.NotFound,
                404,
                ApiErrorCodeHelper.PetNotFound);
        }

        var now = DateTime.UtcNow;
        pet.Status = PetStatus.Deleted;
        pet.DeletedAt = now;
        pet.UpdatedAt = now;

        _unitOfWork.Pets.Update(pet);

        var shareProfile = await _unitOfWork.PetShareProfiles.GetByPetIdAsync(petId, ct);
        if (shareProfile is not null && shareProfile.Status == ShareProfileStatus.Active)
        {
            shareProfile.Status = ShareProfileStatus.Disabled;
            shareProfile.UpdatedAt = now;
            _unitOfWork.PetShareProfiles.Update(shareProfile);
        }

        await _unitOfWork.SaveChangesAsync(ct);
        await _petShareService.InvalidatePublicCacheByPetIdAsync(petId, ct);

        return ApiResponse.Ok(ApiMessageHelper.Pet.DeletePetSuccess);
    }

    private static (DateOnly? BirthDate, bool IsEstimated, string? ErrorMessage) ResolveBirthDate(
        DateOnly? dateOfBirth,
        int? estimatedAgeMonths)
    {
        if (dateOfBirth.HasValue && estimatedAgeMonths.HasValue)
        {
            return (null, false, ApiMessageHelper.Validation.BirthDateAndEstimatedAgeConflict);
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        if (dateOfBirth.HasValue)
        {
            if (dateOfBirth.Value > today)
            {
                return (null, false, ApiMessageHelper.Validation.BirthDateInFuture);
            }

            return (dateOfBirth.Value, false, null);
        }

        if (estimatedAgeMonths.HasValue)
        {
            return (today.AddMonths(-estimatedAgeMonths.Value), true, null);
        }

        return (null, false, null);
    }
}
