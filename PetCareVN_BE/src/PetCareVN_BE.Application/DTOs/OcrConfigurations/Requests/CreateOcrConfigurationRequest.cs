using System.ComponentModel.DataAnnotations;

namespace PetCareVN_BE.Application.DTOs.OcrConfigurations.Requests;

public class CreateOcrConfigurationRequest
{
    [Required(ErrorMessage = "Tên cấu hình OCR không được để trống.")]
    [StringLength(100, MinimumLength = 2, ErrorMessage = "Tên cấu hình phải từ 2 đến 100 ký tự.")]
    public string Name { get; set; } = string.Empty;

    [Required]
    [StringLength(50)]
    public string Provider { get; set; } = "Gemini";

    [Required(ErrorMessage = "Model AI không được để trống.")]
    [StringLength(100)]
    public string Model { get; set; } = "gemini-2.5-flash";

    [StringLength(300)]
    public string? ApiKey { get; set; }

    [Range(0.0, 1.0, ErrorMessage = "Temperature phải nằm trong khoảng 0.0 đến 1.0.")]
    public double Temperature { get; set; } = 0.1;

    [Range(0.0, 1.0, ErrorMessage = "Ngưỡng độ tin cậy phải nằm trong khoảng 0.0 đến 1.0.")]
    public double ConfidenceThreshold { get; set; } = 0.75;

    [Range(0.0, 1.0, ErrorMessage = "Ngưỡng cảnh báo thấp phải nằm trong khoảng 0.0 đến 1.0.")]
    public double LowConfidenceThreshold { get; set; } = 0.50;

    [Range(1, 20, ErrorMessage = "Dung lượng ảnh tối đa phải từ 1 đến 20 MB.")]
    public int MaxImageSizeMb { get; set; } = 5;

    [Range(1, 50, ErrorMessage = "Số mục tối đa mỗi lần quét phải từ 1 đến 50.")]
    public int MaxItemsPerScan { get; set; } = 15;

    [Range(10, 120, ErrorMessage = "Thời gian chờ API phải từ 10 đến 120 giây.")]
    public int TimeoutSeconds { get; set; } = 30;

    [StringLength(1000)]
    public string? CustomPromptNotes { get; set; }

    public bool IsActive { get; set; } = false;
}
