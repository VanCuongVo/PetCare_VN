using System.Text.Json;
using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.API.Extensions;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Requests;
using PetCareVN_BE.Application.DTOs.MedicalRecords.Responses;
using PetCareVN_BE.Application.Interfaces.Services;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.API.Controllers;

[Authorize]
[Route("api/pets/{petId:guid}/medical-records")]
public class MedicalRecordsController : BaseApiController
{
    private static readonly JsonSerializerOptions BatchJsonOptions = new()
    {
        PropertyNameCaseInsensitive = true,
        Converters = { new JsonStringEnumConverter() }
    };

    private readonly IMedicalRecordService _medicalRecordService;

    public MedicalRecordsController(IMedicalRecordService medicalRecordService)
    {
        _medicalRecordService = medicalRecordService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<PagedResponse<MedicalRecordResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetTimeline(
        Guid petId,
        [FromQuery] MedicalRecordQueryRequest query,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.GetTimelineAsync(userId, petId, query, ct);
        return FromApiResponse(response);
    }

    [HttpGet("{recordId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetById(Guid petId, Guid recordId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.GetByIdAsync(userId, petId, recordId, ct);
        return FromApiResponse(response);
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Create(
        Guid petId,
        [FromBody] CreateMedicalRecordRequest request,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.CreateAsync(userId, petId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPost("ocr-scan")]
    [Consumes("multipart/form-data")]
    [ProducesResponseType(typeof(ApiResponse<OcrExtractResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status429TooManyRequests)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status503ServiceUnavailable)]
    public async Task<IActionResult> ScanOcr(
        Guid petId,
        IFormFile? file,
        CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.FileRequired,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        var userId = User.GetUserId();
        await using var stream = file.OpenReadStream();
        var response = await _medicalRecordService.ScanOcrAsync(
            userId,
            petId,
            stream,
            file.FileName,
            file.ContentType,
            ct);

        return FromApiResponse(response);
    }

    [HttpPost("batch")]
    [Consumes("multipart/form-data")]
    [ProducesResponseType(typeof(ApiResponse<List<MedicalRecordResponse>>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> BatchCreate(
        Guid petId,
        [FromForm] string? itemsJson,
        IFormFile? attachmentFile,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(itemsJson))
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.BatchItemsRequired,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        List<CreateMedicalRecordRequest>? items;
        try
        {
            items = JsonSerializer.Deserialize<List<CreateMedicalRecordRequest>>(itemsJson, BatchJsonOptions);
        }
        catch (JsonException)
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.InvalidItemsJson,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        if (items is null || items.Count == 0)
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.BatchItemsRequired,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        var userId = User.GetUserId();
        if (attachmentFile is not null && attachmentFile.Length > 0)
        {
            await using var stream = attachmentFile.OpenReadStream();
            var responseWithFile = await _medicalRecordService.BatchCreateAsync(
                userId,
                petId,
                items,
                stream,
                attachmentFile.FileName,
                attachmentFile.ContentType,
                ct);

            return FromApiResponse(responseWithFile);
        }

        var response = await _medicalRecordService.BatchCreateAsync(userId, petId, items, ct: ct);
        return FromApiResponse(response);
    }

    [HttpPatch("{recordId:guid}/toggle-complete")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ToggleComplete(
        Guid petId,
        Guid recordId,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.ToggleCompleteAsync(userId, petId, recordId, ct);
        return FromApiResponse(response);
    }

    [HttpPut("{recordId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Update(
        Guid petId,
        Guid recordId,
        [FromBody] UpdateMedicalRecordRequest request,
        CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.UpdateAsync(userId, petId, recordId, request, ct);
        return FromApiResponse(response);
    }

    [HttpPost("{recordId:guid}/attachment")]
    [Consumes("multipart/form-data")]
    [ProducesResponseType(typeof(ApiResponse<MedicalRecordAttachmentResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UploadAttachment(
        Guid petId,
        Guid recordId,
        IFormFile? file,
        CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
        {
            return ErrorResponse(
                ApiMessageHelper.Validation.FileRequired,
                StatusCodes.Status400BadRequest,
                ApiErrorCodeHelper.ValidationError);
        }

        var userId = User.GetUserId();
        await using var stream = file.OpenReadStream();
        var response = await _medicalRecordService.UploadAttachmentAsync(
            userId,
            petId,
            recordId,
            stream,
            file.FileName,
            file.ContentType,
            ct);

        return FromApiResponse(response);
    }

    [HttpDelete("{recordId:guid}")]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> Delete(Guid petId, Guid recordId, CancellationToken ct = default)
    {
        var userId = User.GetUserId();
        var response = await _medicalRecordService.DeleteAsync(userId, petId, recordId, ct);
        return FromApiResponse(response);
    }
}
