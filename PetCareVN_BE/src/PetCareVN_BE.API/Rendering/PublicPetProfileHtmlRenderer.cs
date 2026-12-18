using System.Net;
using System.Text;
using PetCareVN_BE.Application.DTOs.PublicProfile.Responses;
using PetCareVN_BE.Domain.Enums;

namespace PetCareVN_BE.API.Rendering;

public static class PublicPetProfileHtmlRenderer
{
    public static string RenderProfilePage(PublicPetProfileResponse data)
    {
        var pet = data.Pet;
        var name = Encode(pet.Name);
        var speciesBreed = string.IsNullOrWhiteSpace(pet.CustomBreedName)
            ? $"{Encode(pet.SpeciesName)} · {Encode(pet.BreedName)}"
            : $"{Encode(pet.SpeciesName)} · {Encode(pet.CustomBreedName)}";

        var genderLabel = pet.Gender switch
        {
            PetGender.Male => "Đực",
            PetGender.Female => "Cái",
            _ => "Chưa rõ"
        };

        var ageLabel = FormatAge(pet.DateOfBirth, pet.IsBirthDateEstimated);
        var weightLabel = pet.WeightKg.HasValue ? $"{pet.WeightKg.Value:0.##} kg" : "Chưa cập nhật";
        var neuteredLabel = pet.IsNeutered ? "Đã triệt sản" : "Chưa triệt sản";

        var sb = new StringBuilder();
        sb.Append("""
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <meta name="robots" content="noindex, nofollow" />
""");
        sb.AppendLine($"  <title>Thẻ Sức Khỏe Thú Cưng — {name} | PetCareVN</title>");
        sb.Append("""
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; background: #f3f6fa; color: #1e293b; line-height: 1.5; padding: 16px; }
    .container { max-width: 640px; margin: 0 auto; }
    .card { background: #fff; border-radius: 16px; padding: 20px; margin-bottom: 14px; box-shadow: 0 2px 10px rgba(15,23,42,0.06); }
    .header { display: flex; align-items: center; gap: 16px; }
    .avatar { width: 76px; height: 76px; border-radius: 50%; object-fit: cover; background: #e2e8f0; flex-shrink: 0; display: flex; align-items: center; justify-content: center; font-size: 30px; font-weight: 700; color: #475569; }
    .pet-name { font-size: 22px; font-weight: 700; color: #0f172a; }
    .pet-sub { color: #64748b; font-size: 14px; margin-top: 2px; }
    .chips { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 14px; }
    .chip { background: #f1f5f9; color: #334155; padding: 5px 11px; border-radius: 999px; font-size: 13px; font-weight: 500; }
    .chip-green { background: #dcfce7; color: #166534; }
    .chip-red { background: #fee2e2; color: #991b1b; }
    .chip-amber { background: #fef3c7; color: #92400e; }
    .alert { border-left: 4px solid #ef4444; background: #fef2f2; color: #7f1d1d; padding: 12px 14px; border-radius: 10px; margin-bottom: 10px; font-size: 14px; }
    .alert-amber { border-left-color: #f59e0b; background: #fffbeb; color: #78350f; }
    .alert strong { display: block; margin-bottom: 2px; }
    .section-title { font-size: 16px; font-weight: 700; color: #0f172a; margin-bottom: 12px; display: flex; align-items: center; justify-content: space-between; }
    .record { border: 1px solid #e2e8f0; border-radius: 12px; padding: 12px 14px; margin-bottom: 10px; }
    .record:last-child { margin-bottom: 0; }
    .record-top { display: flex; justify-content: space-between; align-items: flex-start; gap: 8px; }
    .record-title { font-weight: 600; font-size: 15px; color: #0f172a; }
    .record-meta { font-size: 13px; color: #64748b; margin-top: 4px; }
    .badge { font-size: 12px; font-weight: 600; padding: 3px 9px; border-radius: 999px; white-space: nowrap; }
    .badge-ok { background: #dcfce7; color: #166534; }
    .badge-due { background: #fee2e2; color: #991b1b; }
    .empty { color: #94a3b8; font-size: 14px; font-style: italic; }
    .contact-btn { display: inline-block; margin-top: 8px; background: #0ea5e9; color: #fff; text-decoration: none; padding: 8px 14px; border-radius: 10px; font-weight: 600; font-size: 14px; }
    .footer { text-align: center; color: #94a3b8; font-size: 12px; margin-top: 12px; }
  </style>
</head>
<body>
  <div class="container">
    <div class="card">
      <div class="header">
""");

        if (!string.IsNullOrWhiteSpace(pet.AvatarUrl))
        {
            sb.AppendLine($"        <img class=\"avatar\" src=\"{Encode(pet.AvatarUrl)}\" alt=\"{name}\" />");
        }
        else
        {
            var initial = string.IsNullOrWhiteSpace(pet.Name) ? "P" : Encode(pet.Name.Trim()[..1].ToUpperInvariant());
            sb.AppendLine($"        <div class=\"avatar\">{initial}</div>");
        }

        sb.AppendLine("        <div>");
        sb.AppendLine($"          <div class=\"pet-name\">{name}</div>");
        sb.AppendLine($"          <div class=\"pet-sub\">{speciesBreed}</div>");
        sb.AppendLine("        </div>");
        sb.AppendLine("      </div>");
        sb.AppendLine("      <div class=\"chips\">");
        sb.AppendLine($"        <span class=\"chip\">Giới tính: {genderLabel}</span>");
        sb.AppendLine($"        <span class=\"chip\">Tuổi: {Encode(ageLabel)}</span>");
        sb.AppendLine($"        <span class=\"chip\">Cân nặng: {Encode(weightLabel)}</span>");
        sb.AppendLine($"        <span class=\"chip {(pet.IsNeutered ? "chip-green" : "")}\">{neuteredLabel}</span>");
        if (pet.Status == PetStatus.Deceased)
        {
            sb.AppendLine("        <span class=\"chip chip-red\">Đã mất</span>");
        }
        sb.AppendLine("      </div>");
        sb.AppendLine("    </div>");

        if (!string.IsNullOrWhiteSpace(pet.Allergies) || !string.IsNullOrWhiteSpace(pet.MedicalConditions))
        {
            sb.AppendLine("    <div class=\"card\">");
            sb.AppendLine("      <div class=\"section-title\">Cảnh báo y tế quan trọng</div>");
            if (!string.IsNullOrWhiteSpace(pet.Allergies))
            {
                sb.AppendLine($"      <div class=\"alert\"><strong>Dị ứng:</strong>{Encode(pet.Allergies)}</div>");
            }
            if (!string.IsNullOrWhiteSpace(pet.MedicalConditions))
            {
                sb.AppendLine($"      <div class=\"alert alert-amber\"><strong>Bệnh nền / Lưu ý:</strong>{Encode(pet.MedicalConditions)}</div>");
            }
            sb.AppendLine("    </div>");
        }

        if (data.EmergencyContact is not null
            && (!string.IsNullOrWhiteSpace(data.EmergencyContact.OwnerName)
                || !string.IsNullOrWhiteSpace(data.EmergencyContact.OwnerPhone)))
        {
            sb.AppendLine("    <div class=\"card\">");
            sb.AppendLine("      <div class=\"section-title\">Liên hệ chủ nuôi</div>");
            if (!string.IsNullOrWhiteSpace(data.EmergencyContact.OwnerName))
            {
                sb.AppendLine($"      <div style=\"font-weight:600;\">{Encode(data.EmergencyContact.OwnerName)}</div>");
            }
            if (!string.IsNullOrWhiteSpace(data.EmergencyContact.OwnerPhone))
            {
                var safePhone = Encode(data.EmergencyContact.OwnerPhone);
                sb.AppendLine($"      <a class=\"contact-btn\" href=\"tel:{safePhone}\">Gọi {safePhone}</a>");
            }
            sb.AppendLine("    </div>");
        }

        AppendMedicalSection(sb, "Lịch sử Tiêm phòng", data.Vaccinations, showStatusBadge: true);
        AppendMedicalSection(sb, "Lịch sử Tẩy giun", data.Dewormings, showStatusBadge: true);

        if (data.Checkups.Count > 0)
        {
            AppendMedicalSection(sb, "Lịch sử Khám & Điều trị", data.Checkups, showStatusBadge: false);
        }

        sb.AppendLine($"    <div class=\"footer\">Hồ sơ sức khỏe chia sẻ bởi PetCareVN · Cập nhật {data.GeneratedAt:dd/MM/yyyy HH:mm} UTC</div>");
        sb.AppendLine("  </div>");
        sb.AppendLine("</body>");
        sb.AppendLine("</html>");

        return sb.ToString();
    }

    public static string RenderErrorPage(string title, string message)
    {
        return $$"""
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <meta name="robots" content="noindex, nofollow" />
  <title>{{Encode(title)}} | PetCareVN</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; background: #f3f6fa; color: #1e293b; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; padding: 16px; }
    .box { background: #fff; max-width: 440px; width: 100%; border-radius: 16px; padding: 28px; text-align: center; box-shadow: 0 2px 12px rgba(15,23,42,0.08); }
    h1 { font-size: 20px; margin-bottom: 10px; color: #0f172a; }
    p { font-size: 14px; color: #64748b; line-height: 1.6; }
  </style>
</head>
<body>
  <div class="box">
    <h1>{{Encode(title)}}</h1>
    <p>{{Encode(message)}}</p>
  </div>
</body>
</html>
""";
    }

    private static void AppendMedicalSection(
        StringBuilder sb,
        string sectionTitle,
        List<PublicMedicalItemResponse> items,
        bool showStatusBadge)
    {
        sb.AppendLine("    <div class=\"card\">");
        sb.AppendLine($"      <div class=\"section-title\"><span>{Encode(sectionTitle)}</span><span style=\"font-size:13px;color:#64748b;\">{items.Count} mục</span></div>");

        if (items.Count == 0)
        {
            sb.AppendLine("      <div class=\"empty\">Chưa có dữ liệu ghi nhận.</div>");
        }
        else
        {
            foreach (var item in items)
            {
                sb.AppendLine("      <div class=\"record\">");
                sb.AppendLine("        <div class=\"record-top\">");
                sb.AppendLine($"          <div class=\"record-title\">{Encode(item.Title)}</div>");
                if (showStatusBadge && item.IsUpToDate.HasValue)
                {
                    var badgeClass = item.IsUpToDate.Value ? "badge-ok" : "badge-due";
                    var badgeText = item.IsUpToDate.Value ? "Còn hạn" : "Đến hạn nhắc";
                    sb.AppendLine($"          <span class=\"badge {badgeClass}\">{badgeText}</span>");
                }
                sb.AppendLine("        </div>");

                var metaParts = new List<string> { $"Ngày: {item.EventDate:dd/MM/yyyy}" };
                if (item.NextDueDate.HasValue)
                {
                    metaParts.Add($"Hẹn lại: {item.NextDueDate.Value:dd/MM/yyyy}");
                }
                if (!string.IsNullOrWhiteSpace(item.ClinicName))
                {
                    metaParts.Add(Encode(item.ClinicName));
                }

                sb.AppendLine($"        <div class=\"record-meta\">{string.Join(" · ", metaParts)}</div>");
                sb.AppendLine("      </div>");
            }
        }

        sb.AppendLine("    </div>");
    }

    private static string FormatAge(DateOnly? dob, bool isEstimated)
    {
        if (!dob.HasValue)
        {
            return "Chưa rõ";
        }

        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var totalMonths = Math.Max(0, (today.Year - dob.Value.Year) * 12 + (today.Month - dob.Value.Month));
        var prefix = isEstimated ? "~" : string.Empty;

        if (totalMonths < 12)
        {
            return $"{prefix}{totalMonths} tháng";
        }

        var years = totalMonths / 12;
        var months = totalMonths % 12;
        return months == 0 ? $"{prefix}{years} tuổi" : $"{prefix}{years} tuổi {months} tháng";
    }

    private static string Encode(string? input) => WebUtility.HtmlEncode(input ?? string.Empty);
}
