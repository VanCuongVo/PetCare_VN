# Tài liệu Đặc tả Chi tiết & Quy trình Triển khai Luồng Authentication — PetCareVN_BE

> **Phiên bản:** 1.0  
> **Cập nhật:** 06/12/2026  
> **Công nghệ:** ASP.NET Core 8.0 (Clean Architecture) · PostgreSQL (EF Core 8) · Redis (`StackExchangeRedis`) · JWT Bearer (`HS256`) · Brevo HTTP API v3 · Firebase Admin SDK (`3.7.1`)

---

## 1. Phạm vi & Tổng quan Module Authentication

Module Authentication của **PetCareVN_BE** xử lý toàn bộ nghiệp vụ tài khoản và phiên đăng nhập theo kiến trúc Clean Architecture 4 tầng (`Domain`, `Application`, `Infrastructure`, `API`), bao gồm:

1. Đăng ký tài khoản bằng Email & Mật khẩu (`POST /api/auth/register`).
2. Đăng nhập bằng Email & Mật khẩu (`POST /api/auth/login`).
3. Đăng nhập bằng Google thông qua Firebase ID Token (`POST /api/auth/google-login`).
4. Làm mới phiên đăng nhập theo cơ chế Refresh Token Rotation & chống Reuse Attack (`POST /api/auth/refresh-token`).
5. Đăng xuất 1 thiết bị hoặc toàn bộ thiết bị với Redis Token Blacklist (`POST /api/auth/logout`).
6. Đổi mật khẩu và thu hồi toàn bộ phiên cũ (`POST /api/auth/change-password`).
7. Quên mật khẩu → gửi OTP 6 chữ số qua Brevo → xác thực OTP → đặt lại mật khẩu (`forgot-password`, `verify-otp`, `reset-password`).
8. Lấy thông tin hồ sơ người dùng hiện tại (`GET /api/auth/me`).

---

## 2. Lịch sử Quá trình Xây dựng

1. **Giai đoạn 1 — Khởi tạo nền tảng Auth (`2b8b953`)**:
   - Tạo Clean Architecture 4 tầng, các entity `User`, `RefreshToken`, `PasswordResetOtp`, enum `UserRole` và migration `InitialAuth`.
   - Cài đặt JWT Bearer, Refresh Token Rotation, Redis Blacklist, OTP quên mật khẩu (ban đầu qua SMTP), chuẩn hóa `ApiResponse<T>` và `ExceptionHandlingMiddleware`.
2. **Giai đoạn 2 — Tách ngữ cảnh người dùng hiện tại (`8f81c31`)**:
   - Thêm `ICurrentUserService` / `CurrentUserService` đọc `UserId`, `Email`, `Role`, `TokenJti`, `TokenExpiresAtUtc` từ `HttpContext.User`.
   - Đơn giản hóa `LogoutAsync` để tự động blacklist Access Token hiện tại.
3. **Giai đoạn 3 — Chuẩn hóa Register & Repository (`de6d336`)**:
   - Đổi `RegisterAsync` trả về `201 Created` kèm `UserProfileResponse` (không tự động đăng nhập).
   - Tinh gọn `GenericRepository<T>` hỗ trợ `includes` cho `FirstOrDefaultAsync`.
4. **Giai đoạn 4 — Chuyển gửi mail sang Brevo & tích hợp Google Login (`a5220e7`)**:
   - Xóa hoàn toàn `SmtpEmailService` / `EmailSettings`, thay bằng `BrevoEmailService` gọi trực tiếp Brevo HTTP API v3.
   - Tích hợp `FirebaseAdmin` SDK + `FirebaseAuthService`, thêm cột `FirebaseUid`, cho phép `PasswordHash` nullable, tạo migration `AddFirebaseUidToUser`, bổ sung endpoint `POST /api/auth/google-login`.
5. **Giai đoạn 5 — Kết nối ứng dụng Flutter (`9191ad8`)**:
   - Kết nối toàn bộ luồng xác thực và Google Sign-In phía Flutter với backend.

---

## 3. Chi tiết Cách làm Từng Bước

### Bước 1: Thiết kế tầng Domain & Cơ sở dữ liệu (PostgreSQL + EF Core)

#### 1.1. Các Entity và Enum (`src/PetCareVN_BE.Domain/`)
- `Enums/UserRole.cs`: định nghĩa `User = 0`, `Staff = 1`, `Admin = 2` (lưu trong DB dưới dạng chuỗi nhờ `.HasConversion<string>()`).
- `Entities/User.cs`: kế thừa `BaseEntity` (`Id: Guid`, `CreatedAt`, `UpdatedAt`), gồm các thuộc tính:
  - `FullName` (`varchar(100)`, bắt buộc)
  - `Email` (`varchar(150)`, bắt buộc, unique)
  - `PhoneNumber` (`varchar(20)`, nullable, unique filtered)
  - `PasswordHash` (`varchar(500)`, **nullable** để hỗ trợ user đăng nhập Google chưa đặt mật khẩu)
  - `FirebaseUid` (`varchar(128)`, **nullable**, unique filtered)
  - `AvatarUrl` (`varchar(500)`, nullable)
  - `Role` (`varchar(30)`, mặc định `UserRole.User`)
  - `IsActive` (`boolean`, mặc định `true`)
  - `LastLoginAt` (`timestamptz`, nullable)
- `Entities/RefreshToken.cs`:
  - `UserId` (`uuid`, FK → `Users.Id`, `ON DELETE CASCADE`)
  - `TokenHash` (`varchar(128)`, bắt buộc, unique — lưu chuỗi hex `SHA-256`, không lưu raw token)
  - `ExpiresAt` (`timestamptz`, bắt buộc)
  - `RevokedAt` (`timestamptz`, nullable)
  - `ReplacedByTokenHash` (`varchar(128)`, nullable — lưu hash của token kế nhiệm khi rotate)
  - `DeviceInfo` (`varchar(200)`, nullable)
  - Thuộc tính tính toán: `IsExpired`, `IsRevoked`, `IsActive`.
- `Entities/PasswordResetOtp.cs`:
  - `UserId` (`uuid`, FK → `Users.Id`, `ON DELETE CASCADE`)
  - `OtpHash` (`varchar(128)`, bắt buộc — lưu `SHA-256` của mã OTP)
  - `ExpiresAt` (`timestamptz`, bắt buộc)
  - `IsUsed` (`boolean`, mặc định `false`)
  - `UsedAt` (`timestamptz`, nullable)
  - `AttemptCount` (`int`, mặc định `0`)

#### 1.2. Cấu hình EF Core Fluent API & Index (`src/PetCareVN_BE.Infrastructure/Persistence/Configurations/`)
- `UserConfiguration.cs`:
  - `IX_Users_Email`: Unique index trên `Email`.
  - `IX_Users_PhoneNumber`: Unique filtered index với `HasFilter("\"PhoneNumber\" IS NOT NULL")` để cho phép nhiều user không nhập SĐT.
  - `IX_Users_FirebaseUid`: Unique filtered index với `HasFilter("\"FirebaseUid\" IS NOT NULL")` để cho phép nhiều user đăng ký thường không có `FirebaseUid`.
- `RefreshTokenConfiguration.cs`:
  - `IX_RefreshTokens_TokenHash` (Unique) và `IX_RefreshTokens_UserId`.
- `PasswordResetOtpConfiguration.cs`:
  - `IX_PasswordResetOtps_UserId_IsUsed_ExpiresAt` để truy vấn nhanh OTP đang còn hiệu lực.

#### 1.3. Migrations đã tạo (`src/PetCareVN_BE.Infrastructure/Persistence/Migrations/`)
1. `20261205081036_InitialAuth`: tạo 3 bảng `Users`, `RefreshTokens`, `PasswordResetOtps` cùng khóa ngoại và các index ban đầu.
2. `20261206014218_AddFirebaseUidToUser`: chạy `ALTER TABLE "Users" ALTER COLUMN "PasswordHash" DROP NOT NULL`, thêm cột `"FirebaseUid" varchar(128)` và tạo `IX_Users_FirebaseUid`.

#### 1.4. Các lớp Helper dùng chung (`src/PetCareVN_BE.Domain/Common/Helpers/`)
- `StringHelper`: `NormalizeEmail` (trim + lowercase), `NormalizeNullable` (trim, trả `null` nếu rỗng).
- `SecurityHelper`: `GenerateNumericOtp(length)` dùng `RandomNumberGenerator` an toàn mật mã; `FixedTimeEquals(a, b)` so sánh hằng thời gian chống timing attack.
- `ApiMessageHelper` & `ApiErrorCodeHelper`: gom toàn bộ message tiếng Việt và mã lỗi chuẩn (`BAD_REQUEST`, `VALIDATION_ERROR`, `UNAUTHORIZED`, `TOKEN_REVOKED`, `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`, ...).

---

### Bước 2: Triển khai Mật khẩu, JWT Bearer & Redis Token Blacklist

#### 2.1. Băm mật khẩu (`PasswordHasherService.cs`)
- Sử dụng `Microsoft.AspNetCore.Identity.PasswordHasher<User>` (PBKDF2 kèm salt ngẫu nhiên).
- Đăng ký `Singleton` trong DI: `services.AddSingleton<IPasswordHasherService, PasswordHasherService>();`.
- `VerifyPassword` chấp nhận cả `PasswordVerificationResult.Success` và `SuccessRehashNeeded`.

#### 2.2. Sinh & Xác thực JWT (`JwtSettings.cs`, `JwtTokenService.cs`, `DependencyInjection.cs`)
- Khởi động ứng dụng kiểm tra bắt buộc `JwtSettings:SecretKey` phải có độ dài tối thiểu **32 ký tự**, nếu không ném `InvalidOperationException`.
- `GenerateAccessToken(User user)`:
  - Ký bằng `SymmetricSecurityKey` + `SecurityAlgorithms.HmacSha256`.
  - Gắn 8 claims: `sub`, `ClaimTypes.NameIdentifier` (`user.Id`), `email`, `ClaimTypes.Name` (`user.FullName`), `ClaimTypes.Role` (`user.Role.ToString()`), `jti` (`Guid.NewGuid()`), `iat` (Unix seconds), `iat_ms` (Unix milliseconds).
  - Hết hạn sau `AccessTokenExpirationMinutes` (`60` phút ở Development, `30` phút ở Production).
- `GenerateRefreshToken()`:
  - Sinh 64 bytes ngẫu nhiên bằng `RandomNumberGenerator.GetBytes(64)` → encode `Base64UrlEncoder` làm `rawToken`.
  - Băm `rawToken` bằng `SHA256.HashData` → chuỗi hex làm `tokenHash` để lưu DB.
  - Hết hạn sau `RefreshTokenExpirationDays` (`14` ngày ở Development, `7` ngày ở Production).
- Cấu hình `AddJwtBearer` trong `DependencyInjection.cs`:
  - Bật đủ `ValidateIssuer`, `ValidateAudience`, `ValidateLifetime`, `ValidateIssuerSigningKey` và đặt `ClockSkew = TimeSpan.Zero`.
  - Trong `OnTokenValidated`: đọc `userId`, `jti`, `iat_ms` (fallback `iat * 1000`) từ `context.Principal` → gọi `ITokenBlacklistService.IsAccessTokenBlacklistedAsync(...)`. Nếu bị blacklist, lưu message + errorCode `TOKEN_REVOKED` vào `HttpContext.Items` rồi gọi `context.Fail(...)`.
  - Trong `OnChallenge` (401) và `OnForbidden` (403): ghi thẳng JSON theo đúng định dạng `ApiResponse`.

#### 2.3. Redis Token Blacklist (`RedisSettings.cs`, `RedisTokenBlacklistService.cs`)
- Đăng ký `services.AddStackExchangeRedisCache(...)` với `ConnectionString` và `InstanceName` (`PetCareVN:` / `PetCareVN_Dev:`).
- Quản lý 3 nhóm key trên Redis:
  1. `auth:blacklist:jti:{jti}` (giá trị `"revoked"`, TTL = thời gian sống còn lại của Access Token): chặn 1 Access Token vừa logout.
  2. `auth:blacklist:refresh:{tokenHash}` (giá trị `"revoked"`, TTL = thời gian sống còn lại của Refresh Token): chặn nhanh Refresh Token đã xoay vòng hoặc bị thu hồi.
  3. `auth:blacklist:user:{userId}` (giá trị là Unix timestamp mili-giây `revokedAtMs`, TTL = `AccessTokenExpirationMinutes`): mọi Access Token của user có `issuedAtMs <= revokedAtMs` (hoặc không có `issuedAtMs`) đều bị từ chối.
- `CurrentUserService.cs` đọc `IHttpContextAccessor` để lấy nhanh `UserId`, `Email`, `Role`, `TokenJti`, `TokenExpiresAtUtc` ở tầng Application.

---

### Bước 3: Triển khai Quản lý Phiên (`TokenSessionService.cs`)

Tập trung toàn bộ thao tác cấp phát và thu hồi token tại `src/PetCareVN_BE.Application/Services/TokenSessionService.cs`:

1. `IssueTokensAsync(user, deviceInfo)`:
   - Tạo Access Token + Refresh Token mới.
   - Thêm bản ghi `RefreshToken` (chỉ lưu `TokenHash`) vào UnitOfWork (chưa gọi `SaveChangesAsync`, để `AuthService` commit chung transaction).
   - Trả về `AuthResponse`.
2. `RotateRefreshTokenAsync(existingToken, deviceInfo)`:
   - Tạo cặp token mới cho `existingToken.User`.
   - Đánh dấu `existingToken.RevokedAt = now`, gán `ReplacedByTokenHash = newRefreshHash`, cập nhật DB.
   - Ghi `existingToken.TokenHash` vào Redis blacklist (`BlacklistRefreshTokenAsync`).
   - Lưu bản ghi `RefreshToken` mới (kế thừa `DeviceInfo` cũ nếu request không truyền).
3. `RevokeTokenAsync(token)`:
   - Đánh dấu `RevokedAt = now`, cập nhật DB và blacklist `token.TokenHash` trên Redis.
4. `RevokeAllActiveTokensAsync(userId)`:
   - Tìm toàn bộ `RefreshToken` của `userId` có `RevokedAt == null && ExpiresAt > now`.
   - Đánh dấu thu hồi tất cả trong DB và blacklist từng `TokenHash` vào Redis.
   - Gọi `BlacklistAllUserTokensAsync(userId)` để vô hiệu hóa lập tức mọi Access Token đang lưu hành của user.
5. `BlacklistAccessTokenAsync(jti, expiresAtUtc)`:
   - Đưa `jti` hiện tại vào Redis blacklist nếu còn hạn.

---

### Bước 4: Triển khai Quên mật khẩu OTP & Gửi Email qua Brevo API v3

#### 4.1. Thiết lập tài khoản trên Brevo
1. Vào **Senders, Domains & Dedicated IPs → Senders** → thêm và xác nhận email người gửi (`SenderEmail`).
2. Vào **SMTP & API → tab API Keys** (lưu ý: chọn **API Keys** để lấy key dạng `xkeysib-...`, **không** lấy SMTP Key dạng `xsmtpsib-...`).
3. Chọn chế độ **Restricted**, bật quyền **Transactional email = All** (các quyền khác để `None`) → bấm **Generate** và copy `ApiKey`.

#### 4.2. Cài đặt trong Backend (`BrevoSettings.cs`, `BrevoEmailService.cs`, `DependencyInjection.cs`)
- `BrevoSettings` map section `"Brevo"`: `Enabled` (`bool`), `ApiKey` (`string`), `SenderEmail` (`string`), `SenderName` (`string`, mặc định `"PetCareVN"`).
- Đăng ký `HttpClient` trong `DependencyInjection.cs`:
  ```csharp
  services.Configure<BrevoSettings>(configuration.GetSection(BrevoSettings.SectionName));
  services.AddHttpClient<IEmailService, BrevoEmailService>(client =>
  {
      client.BaseAddress = new Uri("https://api.brevo.com/");
      client.Timeout = TimeSpan.FromSeconds(15);
  });
  ```
- Trong `BrevoEmailService.SendPasswordResetOtpAsync(...)`:
  1. Nếu `Enabled == false` hoặc thiếu `ApiKey` / `SenderEmail` → ghi log warning `[DEV EMAIL FALLBACK]` kèm mã OTP ra console và kết thúc (không throw lỗi để tiện test local).
  2. Dựng nội dung email HTML (escape `fullName` bằng `WebUtility.HtmlEncode`), đóng gói payload JSON gồm `sender`, `to`, `subject`, `htmlContent`.
  3. Gửi `POST v3/smtp/email` kèm header `api-key: <ApiKey>` và `accept: application/json`.
  4. Nếu `!response.IsSuccessStatusCode`: đọc `errorBody`, ghi log error chi tiết và ném `InvalidOperationException`.

#### 4.3. Logic xử lý OTP (`OtpSettings.cs`, `OtpService.cs`)
- Cấu hình mặc định (`OtpSettings`): `ExpiryMinutes = 10`, `MaxAttempts = 5`, `Length = 6`.
- `CreateAndSendResetOtpAsync(user)`:
  1. Tìm mọi OTP chưa dùng & còn hạn của user → đánh dấu `IsUsed = true`, `UsedAt = now`.
  2. Sinh mã 6 chữ số bằng `SecurityHelper.GenerateNumericOtp(6)`.
  3. Băm `SHA-256` bằng `_jwtTokenService.HashToken(otpCode)` và lưu vào bảng `PasswordResetOtps` (`ExpiresAt = now + 10 phút`, `AttemptCount = 0`).
  4. Lưu DB xong mới gọi `_emailService.SendPasswordResetOtpAsync(...)`.
- `ValidateResetOtpAsync(email, otpCode)`:
  1. Chuẩn hóa email → tìm user đang `IsActive`. Nếu không có, trả `400 InvalidOrExpiredOtp`.
  2. Lấy OTP mới nhất có `!IsUsed && ExpiresAt > now`. Nếu không có hoặc đã hết hạn, trả `400 InvalidOrExpiredOtp`.
  3. Nếu `AttemptCount >= MaxAttempts` → đánh dấu `IsUsed = true`, lưu DB và trả `400 OtpMaxAttemptsExceeded`.
  4. Hash `otpCode.Trim()` và so sánh bằng `SecurityHelper.FixedTimeEquals`. Nếu sai: tăng `AttemptCount++` (nếu đạt `MaxAttempts` thì đánh dấu `IsUsed = true`), lưu DB và trả `400 IncorrectOtp`.
  5. Nếu đúng: trả về `(user, otpEntity, null)` (chỉ đánh dấu `IsUsed = true` khi người dùng thực sự gọi bước `reset-password`).

---

### Bước 5: Triển khai Đăng nhập Google qua Firebase Admin SDK

#### 5.1. Thiết lập trên Firebase Console & Project API
1. Tạo project trên Firebase Console → **Authentication → Sign-in method** → bật **Google**.
2. Vào **Project Settings → Service accounts** → bấm **Generate new private key** để tải file JSON.
3. Đổi tên thành `firebase-adminsdk.json` và đặt tại `src/PetCareVN_BE.API/firebase-adminsdk.json` (đã có sẵn trong `.gitignore`).
4. Trong `PetCareVN_BE.API.csproj`, khai báo tự copy file ra thư mục build nếu tồn tại:
   ```xml
   <ItemGroup Condition="Exists('firebase-adminsdk.json')">
     <Content Update="firebase-adminsdk.json">
       <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
     </Content>
   </ItemGroup>
   ```
5. Cài NuGet package `FirebaseAdmin` (`3.7.1`) vào `src/PetCareVN_BE.Infrastructure`.

#### 5.2. Cài đặt Service xác thực Firebase (`IFirebaseAuthService.cs`, `FirebaseSettings.cs`, `FirebaseAuthService.cs`)
- `IFirebaseAuthService` (tầng Application) định nghĩa record `FirebaseUserInfo(Uid, Email, EmailVerified, FullName, AvatarUrl)` và method `VerifyIdTokenAsync(string idToken, CancellationToken ct)`.
- `FirebaseSettings` map section `"Firebase"`: `CredentialPath` (mặc định `"firebase-adminsdk.json"`) và `CredentialJson` (dùng khi deploy cloud bằng biến môi trường).
- `FirebaseAuthService` đăng ký `Singleton` trong `DependencyInjection.cs`:
  1. Khởi tạo `FirebaseApp.DefaultInstance` an toàn đa luồng (double-checked lock).
  2. Thứ tự nạp thông tin xác thực:
     - Ưu tiên 1: `_settings.CredentialJson` (`CredentialFactory.FromJson<ServiceAccountCredential>(...).ToGoogleCredential()`).
     - Ưu tiên 2: `_settings.CredentialPath` (tìm theo đường dẫn tuyệt đối → `Directory.GetCurrentDirectory()` → `AppContext.BaseDirectory`, nạp qua `CredentialFactory.FromFile<ServiceAccountCredential>(...).ToGoogleCredential()`).
     - Ưu tiên 3: `GoogleCredential.GetApplicationDefault()` (biến môi trường `GOOGLE_APPLICATION_CREDENTIALS`).
     - Nếu cả 3 đều không có → ném `AppException(ApiMessageHelper.Auth.FirebaseNotConfigured, 503)`.
  3. Gọi `FirebaseAuth.GetAuth(app).VerifyIdTokenAsync(idToken, checkRevoked: true, cancellationToken: ct)`.
  4. Bắt `FirebaseAuthException` → ghi log warning và trả `null`.
  5. Trích xuất các claim `email`, `email_verified`, `name`, `picture` cùng `decodedToken.Uid`. Nếu thiếu `email` thì trả `null`.

#### 5.3. Logic nghiệp vụ trong `AuthService.LoginWithGoogleAsync`
1. Gọi `_firebaseAuthService.VerifyIdTokenAsync(request.IdToken.Trim(), ct)` → nếu `null` trả `401 Unauthorized` (`InvalidGoogleToken`).
2. Kiểm tra `firebaseUser.EmailVerified == true` → nếu `false` trả `403 Forbidden` (`GoogleEmailNotVerified`).
3. Chuẩn hóa email → tìm user trong DB theo thứ tự:
   - Trước tiên tìm theo `FirebaseUid == firebaseUser.Uid`.
   - Nếu chưa thấy, tìm theo `Email == normalizedEmail` (để liên kết với tài khoản đã đăng ký trước đó).
4. **Nếu chưa có user nào**:
   - Lấy `FullName` từ Google (cắt tối đa 100 ký tự; nếu trống lấy phần trước `@` của email).
   - Lấy `AvatarUrl` (cắt tối đa 500 ký tự).
   - Tạo `User` mới với `PasswordHash = null`, `FirebaseUid = firebaseUser.Uid`, `Role = UserRole.User`, `IsActive = true`, `CreatedAt = now`, `LastLoginAt = now`.
5. **Nếu đã có user**:
   - Kiểm tra `user.IsActive` → nếu `false` trả `403 Forbidden` (`AccountDisabled`).
   - Nếu `user.FirebaseUid` đang trống → gán `firebaseUser.Uid` (tự động link tài khoản).
   - Nếu `user.AvatarUrl` đang trống và Google có ảnh → cập nhật `AvatarUrl`.
   - Cập nhật `LastLoginAt = now`, `UpdatedAt = now`.
6. Gọi `_tokenSessionService.IssueTokensAsync(user, request.DeviceInfo, ct)` → lưu DB → trả `200 OK` kèm `AuthResponse` (Access Token + Refresh Token nội bộ của PetCareVN).
7. **Xử lý an toàn cho tài khoản Google chưa có mật khẩu**:
   - Trong `LoginAsync` và `ChangePasswordAsync`: nếu `string.IsNullOrWhiteSpace(user.PasswordHash)` → trả ngay `400 Bad Request` (`PasswordLoginNotSupported`), không gọi `_passwordHasher.VerifyPassword(...)`.
   - Nếu user Google muốn đặt mật khẩu để đăng nhập song song bằng Email/Password, có thể dùng luồng `forgot-password` → `reset-password` (vì `ResetPasswordAsync` không cần mật khẩu cũ và sẽ ghi `PasswordHash` mới).

---

## 4. Đặc tả Chi tiết API (`/api/auth`)

### 4.1. Format phản hồi chuẩn (`ApiResponse<T>`)

Tất cả endpoint và middleware (`ExceptionHandlingMiddleware`, `StatusCodeResponseExtensions`, `InvalidModelStateResponseFactory`) đều trả JSON thống nhất:

```json
{
  "success": true,
  "statusCode": 200,
  "errorCode": null,
  "message": "Đăng nhập thành công.",
  "data": {},
  "errors": null,
  "timestamp": "2026-12-06T08:30:00Z"
}
```

**Bảng mã lỗi (`errorCode`) thường gặp:**

| HTTP Status | `errorCode` | Trường hợp xảy ra |
|---|---|---|
| `400` | `VALIDATION_ERROR` | Dữ liệu đầu vào sai định dạng (DataAnnotations) |
| `400` | `BAD_REQUEST` | OTP sai/hết hạn/quá 5 lần, sai mật khẩu hiện tại, mật khẩu mới trùng cũ, user Google chưa có mật khẩu |
| `401` | `UNAUTHORIZED` | Sai email/mật khẩu, thiếu JWT, JWT hết hạn, Google/Firebase ID token sai |
| `401` | `TOKEN_REVOKED` | Access Token đã bị blacklist, user bị thu hồi toàn bộ phiên, hoặc phát hiện reuse Refresh Token |
| `403` | `FORBIDDEN` | Tài khoản bị vô hiệu hóa (`IsActive = false`), email Google chưa xác thực |
| `404` | `NOT_FOUND` | Không tìm thấy tài khoản |
| `409` | `CONFLICT` | Email hoặc số điện thoại đã đăng ký |
| `503` | `INTERNAL_SERVER_ERROR` | Chưa cấu hình Firebase Admin SDK |

---

### 4.2. Chi tiết 10 Endpoints (`AuthController.cs`)

#### 1. `POST /api/auth/register` (Public)
- **Request (`RegisterRequest`)**:
  - `fullName` (`string`, bắt buộc, `2–100` ký tự)
  - `email` (`string`, bắt buộc, đúng định dạng email, tối đa `150` ký tự)
  - `phoneNumber` (`string?`, tùy chọn, đúng định dạng SĐT, tối đa `20` ký tự)
  - `password` (`string`, bắt buộc, `6–100` ký tự)
  - `confirmPassword` (`string`, bắt buộc, khớp `password`)
- **Luồng xử lý**: Chuẩn hóa email & SĐT → kiểm tra trùng email (`409`) → kiểm tra trùng SĐT (`409`) → băm mật khẩu → lưu user với `Role = User`, `IsActive = true`.
- **Response**: `201 Created` → `ApiResponse<UserProfileResponse>`.

#### 2. `POST /api/auth/login` (Public)
- **Request (`LoginRequest`)**:
  - `email` (`string`, bắt buộc, đúng định dạng email)
  - `password` (`string`, bắt buộc)
  - `deviceInfo` (`string?`, tối đa `200` ký tự)
- **Luồng xử lý**: Tìm user theo email (`401`) → kiểm tra `IsActive` (`403`) → kiểm tra có `PasswordHash` (`400`) → verify password (`401`) → cập nhật `LastLoginAt` → phát cặp JWT + Refresh Token.
- **Response**: `200 OK` → `ApiResponse<AuthResponse>` (`accessToken`, `refreshToken`, `accessTokenExpiresAt`, `refreshTokenExpiresAt`, `user`).

#### 3. `POST /api/auth/google-login` (Public)
- **Request (`GoogleLoginRequest`)**:
  - `idToken` (`string`, bắt buộc — Firebase ID Token từ Flutter sau khi Google Sign-In)
  - `deviceInfo` (`string?`, tối đa `200` ký tự)
- **Luồng xử lý**: Verify `idToken` qua Firebase Admin SDK (`401`) → kiểm tra `EmailVerified` (`403`) → tìm theo `FirebaseUid` hoặc link theo `Email` (hoặc tạo mới nếu chưa có) → kiểm tra `IsActive` (`403`) → phát cặp JWT + Refresh Token nội bộ.
- **Response**: `200 OK` → `ApiResponse<AuthResponse>`.

#### 4. `POST /api/auth/refresh-token` (Public)
- **Request (`RefreshTokenRequest`)**:
  - `refreshToken` (`string`, bắt buộc)
  - `deviceInfo` (`string?`, tối đa `200` ký tự)
- **Luồng xử lý**: Hash `SHA-256` → kiểm tra Redis blacklist (`401 TOKEN_REVOKED`) → tìm trong DB kèm `User` (`401`) → nếu `IsRevoked == true` thì thu hồi toàn bộ phiên của user (`401 TOKEN_REVOKED`) → kiểm tra `IsExpired` (`401`) & `User.IsActive` (`403`) → xoay vòng (revoke + blacklist token cũ, phát cặp token mới).
- **Response**: `200 OK` → `ApiResponse<AuthResponse>`.

#### 5. `POST /api/auth/logout` (Bearer JWT)
- **Request (`LogoutRequest?` — có thể bỏ trống)**:
  - `refreshToken` (`string?`)
  - `logoutAllDevices` (`bool`, mặc định `false`)
- **Luồng xử lý**:
  - Luôn blacklist `jti` của Access Token hiện tại vào Redis.
  - Nếu `request == null` hoặc `logoutAllDevices == true` hoặc `refreshToken` trống → gọi `RevokeAllActiveTokensAsync(userId)`.
  - Ngược lại → chỉ thu hồi đúng `refreshToken` thuộc `userId` hiện tại.
- **Response**: `200 OK` → `ApiResponse`.

#### 6. `POST /api/auth/change-password` (Bearer JWT)
- **Request (`ChangePasswordRequest`)**:
  - `currentPassword` (`string`, bắt buộc)
  - `newPassword` (`string`, bắt buộc, `6–100` ký tự)
  - `confirmNewPassword` (`string`, bắt buộc, khớp `newPassword`)
- **Luồng xử lý**: Lấy user theo `userId` (`404`) → kiểm tra `IsActive` (`403`) → kiểm tra đã có `PasswordHash` (`400`) → verify `currentPassword` (`400`) → kiểm tra khác mật khẩu cũ (`400`) → cập nhật `PasswordHash` → thu hồi toàn bộ phiên đang hoạt động trên mọi thiết bị.
- **Response**: `200 OK` → `ApiResponse`.

#### 7. `POST /api/auth/forgot-password` (Public)
- **Request (`ForgotPasswordRequest`)**:
  - `email` (`string`, bắt buộc, đúng định dạng email)
- **Luồng xử lý**: Tìm user theo email; nếu tồn tại và `IsActive` → hủy OTP cũ, tạo OTP 6 số mới, lưu hash `SHA-256` (hạn 10 phút) và gửi email qua Brevo API. Luôn trả `200 OK` (chống dò email).
- **Response**: `200 OK` → `ApiResponse`.

#### 8. `POST /api/auth/verify-otp` (Public)
- **Request (`VerifyOtpRequest`)**:
  - `email` (`string`, bắt buộc, đúng định dạng email)
  - `otp` (`string`, bắt buộc, regex `^\d{6}$`)
- **Luồng xử lý**: Kiểm tra OTP hợp lệ (chưa dùng, còn hạn, dưới 5 lần sai, khớp hash `FixedTimeEquals`); nếu sai tăng `AttemptCount` và trả `400`.
- **Response**: `200 OK` → `ApiResponse`.

#### 9. `POST /api/auth/reset-password` (Public)
- **Request (`ResetPasswordRequest`)**:
  - `email` (`string`, bắt buộc, đúng định dạng email)
  - `otp` (`string`, bắt buộc, regex `^\d{6}$`)
  - `newPassword` (`string`, bắt buộc, `6–100` ký tự)
  - `confirmNewPassword` (`string`, bắt buộc, khớp `newPassword`)
- **Luồng xử lý**: Validate lại OTP (`400` nếu không hợp lệ) → đánh dấu OTP `IsUsed = true`, `UsedAt = now` → cập nhật `PasswordHash` mới → gọi `RevokeAllActiveTokensAsync(user.Id)` để đăng xuất toàn bộ phiên cũ.
- **Response**: `200 OK` → `ApiResponse`.

#### 10. `GET /api/auth/me` (Bearer JWT)
- **Luồng xử lý**: Lấy `userId` từ JWT claims (`User.GetUserId()`) → tìm user trong DB (`404` nếu không tồn tại).
- **Response**: `200 OK` → `ApiResponse<UserProfileResponse>`.

---

## 5. Cấu hình Hệ thống & Lệnh Vận hành

### 5.1. Cấu hình mẫu (`appsettings.Development.json` / `appsettings.json`)

> **Bảo mật:** Các file `appsettings.json`, `appsettings.Development.json`, `firebase-adminsdk.json` đã được đưa vào `.gitignore`, không commit secret thật lên Git.

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "Host=localhost;Port=5432;Database=petcarevn_dev;Username=postgres;Password=<DB_PASSWORD>"
  },
  "JwtSettings": {
    "SecretKey": "<CHUOI_BI_MAT_TOI_THIEU_32_KY_TU>",
    "Issuer": "PetCareVN_BE",
    "Audience": "PetCareVN_Clients",
    "AccessTokenExpirationMinutes": 60,
    "RefreshTokenExpirationDays": 14
  },
  "Brevo": {
    "Enabled": true,
    "ApiKey": "xkeysib-<BREVO_API_KEY>",
    "SenderEmail": "<VERIFIED_SENDER_EMAIL>",
    "SenderName": "PetCareVN"
  },
  "Firebase": {
    "CredentialPath": "firebase-adminsdk.json"
  },
  "OtpSettings": {
    "ExpiryMinutes": 10,
    "MaxAttempts": 5,
    "Length": 6
  },
  "RedisSettings": {
    "ConnectionString": "<REDIS_HOST>:<PORT>,user=default,password=<REDIS_PASSWORD>,abortConnect=False",
    "InstanceName": "PetCareVN_Dev:"
  }
}
```

### 5.2. Biến môi trường khi deploy Production
- `ConnectionStrings__DefaultConnection`
- `JwtSettings__SecretKey`
- `Brevo__Enabled=true`
- `Brevo__ApiKey` *(key dạng `xkeysib-...`, quyền `Transactional email: All`)*
- `Brevo__SenderEmail` *(email đã verify trên Brevo Senders)*
- `Firebase__CredentialJson` *(nội dung JSON của Service Account nếu không mount file)*
- `RedisSettings__ConnectionString`

### 5.3. Các lệnh thao tác thực tế

```powershell
# Kiểm tra / bật dịch vụ PostgreSQL trên Windows (PowerShell Administrator)
Start-Service postgresql-x64-14

# Build toàn bộ solution
dotnet build

# Tạo migration mới khi sửa Entity / Configuration
dotnet ef migrations add <TenMigration> --project src/PetCareVN_BE.Infrastructure --startup-project src/PetCareVN_BE.API --output-dir Persistence/Migrations

# Áp dụng migration xuống DB (Development: petcarevn_dev)
dotnet ef database update --project src/PetCareVN_BE.Infrastructure --startup-project src/PetCareVN_BE.API -- --environment Development

# Hoặc chỉ định trực tiếp connection string (ví dụ petcarevn_db)
dotnet ef database update --project src/PetCareVN_BE.Infrastructure --startup-project src/PetCareVN_BE.API --connection "Host=localhost;Port=5432;Database=petcarevn_db;Username=postgres;Password=<DB_PASSWORD>"

# Chạy API local (Swagger tại http://localhost:5050/swagger)
dotnet run --project src/PetCareVN_BE.API
```
