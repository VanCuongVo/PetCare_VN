using Microsoft.AspNetCore.Mvc;
using PetCareVN_BE.Application.Common.Models;
using PetCareVN_BE.Domain.Common.Helpers;

namespace PetCareVN_BE.API.Controllers;

[ApiController]
public abstract class BaseApiController : ControllerBase
{
    protected IActionResult FromApiResponse<T>(ApiResponse<T> response)
    {
        return StatusCode(response.StatusCode, response);
    }

    protected IActionResult OkResponse<T>(T data, string message = ApiMessageHelper.Common.Success)
    {
        return Ok(ApiResponse<T>.Ok(data, message, StatusCodes.Status200OK));
    }

    protected IActionResult OkResponse(string message = ApiMessageHelper.Common.Success)
    {
        return Ok(ApiResponse.Ok(message, StatusCodes.Status200OK));
    }

    protected IActionResult CreatedResponse<T>(T data, string message = ApiMessageHelper.Common.Created)
    {
        return StatusCode(StatusCodes.Status201Created, ApiResponse<T>.Created(data, message));
    }

    protected IActionResult ErrorResponse(
        string message,
        int statusCode = StatusCodes.Status400BadRequest,
        string? errorCode = null,
        IDictionary<string, string[]>? errors = null)
    {
        return StatusCode(statusCode, ApiResponse.Fail(message, statusCode, errorCode, errors));
    }
}
