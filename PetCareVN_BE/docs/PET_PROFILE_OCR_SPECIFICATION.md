# Tài liệu Đặc tả Chi tiết — Phân hệ 1: Hồ sơ Thú cưng & Sổ Y bạ OCR (PetCareVN_BE)

> **Phiên bản:** 1.0
> **Cập nhật:** 08/12/2026
> **Công nghệ:** ASP.NET Core 8.0 (Clean Architecture 4 tầng) · PostgreSQL (EF Core 8) · Redis (`StackExchangeRedis`) · JWT Bearer · Flutter Mobile Client

---

## 1. Phạm vi & Mục tiêu Phân hệ

Phân hệ 1 xây dựng hệ thống quản lý hồ sơ sức khỏe số hóa cho thú cưng thuộc sở hữu của người dùng đã xác thực (`User`), gồm 5 phần gọn nhẹ:

1. **Danh mục động do Admin quản lý (`PetSpecies`, `PetBreeds`, `MedicalRecordTypes`):** Admin toàn quyền thêm/sửa/đổi trạng thái/xóa Loài, Giống (1 Loài → N Giống) và Phân loại mốc y tế thay vì hardcode enum.
2. **Hồ sơ Thú cưng (`Pets`):** Tạo, xem danh sách, xem chi tiết, cập nhật, đổi trạng thái / xóa mềm hồ sơ thú cưng và tải ảnh đại diện.
3. **Quét OCR Sổ tiêm / Hóa đơn khám (Stateless OCR → Xác nhận → Lưu thẳng `MedicalRecords`):** Chụp ảnh hoặc chọn ảnh từ thư viện → BE gọi AI trích xuất JSON trả ngay cho màn hình xác nhận trên Flutter → người dùng kiểm tra, chỉnh sửa rồi lưu trực tiếp vào bảng `MedicalRecords`.
4. **Lịch sử Y tế theo Dòng thời gian (`MedicalRecords`):** Lưu thống nhất toàn bộ lịch sử tiêm phòng, tẩy giun, khám bệnh..., hỗ trợ lọc theo `MedicalRecordTypes`, tìm kiếm, phân trang và đính kèm ảnh chứng từ gốc.
5. **Mã QR Hồ sơ Công khai (`PetShareProfiles` — Bản nâng cao):** Tạo link/mã QR ẩn danh để bác sĩ thú y hoặc dịch vụ pet hotel quét nhanh, xem trang web tóm tắt lịch sử tiêm phòng & cảnh báo dị ứng mà không cần đăng nhập.

---

## 2. Luồng Nghiệp vụ Chính

### 2.1. Luồng Quét OCR (Stateless — Không lưu bảng nháp)

1. **Bước 1 — Gửi ảnh trích xuất (`POST /api/pets/{petId}/medical-records/ocr-scan`):**
   - Người dùng chụp ảnh hoặc chọn ảnh từ thư viện trên Flutter và gửi `multipart/form-data` lên BE.
   - BE kiểm tra quyền sở hữu `petId`, Rate Limit trên Redis, định dạng & dung lượng ảnh (`JPEG`/`PNG`/`WebP`, `<= 5MB`).
   - BE lấy danh sách `MedicalRecordTypes` có `Status == Active` + tên loài của thú cưng làm ngữ cảnh, gửi ảnh trực tiếp sang dịch vụ AI Vision OCR để trích xuất JSON có cấu trúc (hỗ trợ nhiều mũi tiêm/thuốc trên cùng 1 ảnh + điểm tin cậy `confidence`).
   - BE map mã loại do AI trả về sang `recordTypeId` tương ứng rồi trả thẳng danh sách mục trích xuất về Flutter **mà không tạo bản ghi rác trong DB**.
2. **Bước 2 — Kiểm tra & Lưu vào `MedicalRecords` (`POST /api/pets/{petId}/medical-records/batch`):**
   - Flutter hiển thị màn hình xác nhận để người dùng sửa nhanh loại mốc y tế, tên thuốc, ngày tiêm, phòng khám, ngày hẹn tái chủng (hoặc xóa dòng sai / thêm dòng thiếu).
   - Khi người dùng bấm **Lưu**, Flutter gửi danh sách mục đã duyệt (kèm ảnh chứng từ gốc nếu muốn đính kèm) để BE upload ảnh và lưu thẳng vào bảng `MedicalRecords` trong 1 transaction.

### 2.2. Luồng Mã QR Hồ sơ Công khai

1. **Chủ nuôi bật chia sẻ (`PUT /api/pets/{petId}/share-profile`):**
   - BE sinh `ShareToken` ngẫu nhiên (không dùng `PetId` trực tiếp), lưu cấu hình ẩn/hiện thông tin và `Status = Active` vào `PetShareProfiles`, đồng thời xóa cache cũ.
   - Trả `shareUrl` + `shareToken` về Flutter để ứng dụng tự vẽ mã QR.
2. **Bác sĩ / Pet Hotel quét mã (`GET /p/{shareToken}` hoặc `GET /api/public/pets/{shareToken}`):**
   - BE kiểm tra cache Redis (`pet:public:{shareToken}`). Nếu chưa có, truy vấn DB các hồ sơ có `Status == Active`, lấy thông tin cơ bản thú cưng + cảnh báo dị ứng/bệnh nền + lịch sử tiêm phòng/tẩy giun (chỉ lấy field được phép) rồi cache TTL 5 phút.
   - Trả về trang web tóm tắt mobile-friendly xem trực tiếp trên trình duyệt không cần đăng nhập hay cài app.

---

## 3. Thiết kế Tầng Domain & Cơ sở dữ liệu (PostgreSQL + EF Core)

### 3.1. Sơ đồ Quan hệ Thực thể (ERD — 6 bảng chuẩn 3NF)

```mermaid
erDiagram
    Users ||--o{ Pets : "owns"
    PetSpecies ||--o{ PetBreeds : "has"
    PetBreeds ||--o{ Pets : "classifies"
    MedicalRecordTypes ||--o{ MedicalRecords : "categorizes"
    Pets ||--o{ MedicalRecords : "has"
    Pets ||--o| PetShareProfiles : "has_optional"

    PetSpecies {
        uuid Id PK
        varchar Code UK
        varchar Name UK
        varchar IconUrl
        int DisplayOrder
        varchar Status
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }

    PetBreeds {
        uuid Id PK
        uuid SpeciesId FK
        varchar Name
        int DisplayOrder
        varchar Status
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }

    Pets {
        uuid Id PK
        uuid UserId FK
        uuid BreedId FK
        varchar CustomBreedName
        varchar Name
        varchar Gender
        date DateOfBirth
        boolean IsBirthDateEstimated
        decimal WeightKg
        boolean IsNeutered
        text Allergies
        text MedicalConditions
        varchar AvatarUrl
        varchar Status
        timestamptz DeletedAt
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }

    MedicalRecordTypes {
        uuid Id PK
        varchar Code UK
        varchar Name UK
        varchar IconUrl
        varchar ColorHex
        int DisplayOrder
        varchar Status
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }

    MedicalRecords {
        uuid Id PK
        uuid PetId FK
        uuid RecordTypeId FK
        varchar Title
        date EventDate
        date NextDueDate
        varchar ClinicName
        varchar VeterinarianName
        text Notes
        varchar AttachmentUrl
        varchar Status
        timestamptz DeletedAt
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }

    PetShareProfiles {
        uuid Id PK
        uuid PetId FK
        varchar ShareToken UK
        varchar Status
        boolean ShowOwnerName
        boolean ShowOwnerPhone
        boolean ShowCheckupHistory
        int ViewCount
        timestamptz LastViewedAt
        timestamptz CreatedAt
        timestamptz UpdatedAt
    }
```

### 3.2. Các Enum của Phân hệ 1 (`src/PetCareVN_BE.Domain/Enums/`)

Tất cả enum lưu xuống PostgreSQL dạng chuỗi (`.HasConversion<string>()`) đồng bộ với `UserRole`:

| Enum                   | Giá trị                             | Bảng sử dụng                                       | Ý nghĩa                                                                                                                                          |
| ---------------------- | ------------------------------------- | ----------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `PetGender`          | `Male`, `Female`, `Unknown`     | `Pets`                                              | Giới tính thú cưng                                                                                                                             |
| `CatalogStatus`      | `Active`, `Inactive`, `Deleted` | `PetSpecies`, `PetBreeds`, `MedicalRecordTypes` | Trạng thái danh mục động do Admin quản lý (`Active`: hiển thị cho user chọn; `Inactive`: tạm ẩn; `Deleted`: đã xóa mềm)      |
| `PetStatus`          | `Active`, `Deceased`, `Deleted` | `Pets`                                              | Trạng thái thú cưng (`Active`: đang chăm sóc; `Deceased`: đã mất — giữ lịch sử, ngừng nhắc lịch; `Deleted`: đã xóa mềm) |
| `RecordStatus`       | `Active`, `Deleted`               | `MedicalRecords`                                    | Trạng thái bản ghi y tế (`Active`: hiển thị trên Timeline; `Deleted`: đã xóa mềm)                                                   |
| `ShareProfileStatus` | `Active`, `Disabled`              | `PetShareProfiles`                                  | Trạng thái chia sẻ QR (`Active`: cho phép quét xem công khai; `Disabled`: tạm tắt chia sẻ)                                            |

### 3.3. Chi tiết 6 Bảng & Quy tắc Thiết kế

#### 1. Bảng `PetSpecies` (Danh mục Loài — Admin CRUD, kế thừa `BaseEntity`)

- `Code` (`varchar(30)`, bắt buộc, Unique, UPPERCASE — VD: `"DOG"`, `"CAT"`)
- `Name` (`varchar(100)`, bắt buộc, Unique — VD: `"Chó"`, `"Mèo"`)
- `IconUrl` (`varchar(500)`, nullable)
- `DisplayOrder` (`int`, mặc định `0`)
- `Status` (`varchar(20)`, enum `CatalogStatus`, mặc định `CatalogStatus.Active`)
- **Indexes:** `IX_PetSpecies_Code` (Unique), `IX_PetSpecies_Name` (Unique), `IX_PetSpecies_Status_DisplayOrder`.

#### 2. Bảng `PetBreeds` (Danh mục Giống/Loại — 1 Loài có nhiều Giống, Admin CRUD, kế thừa `BaseEntity`)

- `SpeciesId` (`uuid`, bắt buộc, FK → `PetSpecies.Id`, `ON DELETE RESTRICT`)
- `Name` (`varchar(100)`, bắt buộc — VD: `"Poodle"`, `"Corgi"`, `"Husky"`, `"Chó ta / Lai"`, `"Khác"`, `"Mèo Anh lông ngắn"`)
- `DisplayOrder` (`int`, mặc định `0` — mục `"Khác / Giống lai"` xếp cuối)
- `Status` (`varchar(20)`, enum `CatalogStatus`, mặc định `CatalogStatus.Active`)
- **Indexes:** `IX_PetBreeds_SpeciesId_Name` (Unique composite), `IX_PetBreeds_SpeciesId_Status_DisplayOrder`.

#### 3. Bảng `Pets` (Hồ sơ Thú cưng của User, kế thừa `BaseEntity`)

- `UserId` (`uuid`, FK → `Users.Id`, `ON DELETE CASCADE`)
- `BreedId` (`uuid`, bắt buộc, FK → `PetBreeds.Id`, `ON DELETE RESTRICT`) — tự suy ra Loài qua `Breed.Species`, chuẩn 3NF, không lặp `SpeciesId`.
- `CustomBreedName` (`varchar(100)`, nullable — dùng khi user chọn giống `"Khác / Giống lai"` và muốn ghi tên giống riêng)
- `Name` (`varchar(100)`, bắt buộc)
- `Gender` (`varchar(20)`, enum `PetGender`, mặc định `PetGender.Unknown`)
- `DateOfBirth` (`date`, nullable) & `IsBirthDateEstimated` (`boolean`, mặc định `false`):
  > [!TIP]
  > Nếu người dùng nhập tuổi ước lượng (VD: `estimatedAgeMonths = 8`), BE tự quy đổi `DateOfBirth = Today.AddMonths(-8)` và bật `IsBirthDateEstimated = true` để tuổi vẫn tự động tăng theo thời gian và UI hiển thị dấu `~`.
  >
- `WeightKg` (`numeric(5,2)`, nullable, khoảng hợp lệ `0.05 – 150.00`)
- `IsNeutered` (`boolean`, mặc định `false`)
- `Allergies` (`varchar(500)`, nullable — cảnh báo dị ứng)
- `MedicalConditions` (`varchar(1000)`, nullable — bệnh nền mãn tính)
- `AvatarUrl` (`varchar(500)`, nullable)
- `Status` (`varchar(20)`, enum `PetStatus`, mặc định `PetStatus.Active`)
- `DeletedAt` (`timestamptz`, nullable — ghi nhận thời điểm chuyển sang `PetStatus.Deleted`)
- **Indexes:** `IX_Pets_UserId_Status`, `IX_Pets_BreedId`.

#### 4. Bảng `MedicalRecordTypes` (Danh mục Phân loại Mốc Y tế — Admin CRUD, kế thừa `BaseEntity`)

- `Code` (`varchar(30)`, bắt buộc, Unique, UPPERCASE — seed mặc định: `"VACCINATION"`, `"DEWORMING"`, `"CHECKUP"`, `"SURGERY"`, `"OTHER"`)
- `Name` (`varchar(100)`, bắt buộc, Unique — VD: `"Tiêm phòng"`, `"Tẩy giun"`, `"Khám bệnh"`, `"Phẫu thuật"`, `"Khác"`)
- `IconUrl` (`varchar(500)`, nullable — icon hiển thị trên dòng thời gian Timeline)
- `ColorHex` (`varchar(20)`, nullable — màu badge/tag trên Timeline, VD: `"#22C55E"`, `"#F59E0B"`)
- `DisplayOrder` (`int`, mặc định `0`)
- `Status` (`varchar(20)`, enum `CatalogStatus`, mặc định `CatalogStatus.Active`)
- **Indexes:** `IX_MedicalRecordTypes_Code` (Unique), `IX_MedicalRecordTypes_Name` (Unique), `IX_MedicalRecordTypes_Status_DisplayOrder`.

#### 5. Bảng `MedicalRecords` (Sổ y bạ & Dòng thời gian, kế thừa `BaseEntity`)

- `PetId` (`uuid`, FK → `Pets.Id`, `ON DELETE CASCADE`)
- `RecordTypeId` (`uuid`, bắt buộc, FK → `MedicalRecordTypes.Id`, `ON DELETE RESTRICT`)
- `Title` (`varchar(200)`, bắt buộc — tên vắc-xin / tên thuốc / nội dung khám chính)
- `EventDate` (`date`, bắt buộc — ngày tiêm / ngày tẩy giun / ngày khám)
- `NextDueDate` (`date`, nullable — ngày hẹn tái chủng / tái khám, ràng buộc `NextDueDate >= EventDate`)
- `ClinicName` (`varchar(200)`, nullable)
- `VeterinarianName` (`varchar(100)`, nullable)
- `Notes` (`varchar(2000)`, nullable — số lô vắc-xin, liều lượng, triệu chứng, chẩn đoán...)
- `AttachmentUrl` (`varchar(500)`, nullable — link ảnh sổ tiêm / hóa đơn gốc đính kèm)
- `Status` (`varchar(20)`, enum `RecordStatus`, mặc định `RecordStatus.Active`)
- `DeletedAt` (`timestamptz`, nullable)
- **Indexes:**
  - `IX_MedicalRecords_PetId_Status_EventDate` trên `(PetId, Status, EventDate DESC)` — tối ưu Timeline.
  - `IX_MedicalRecords_PetId_RecordTypeId_EventDate` — tối ưu lọc theo phân loại.
  - `IX_MedicalRecords_NextDueDate` (filtered `WHERE "NextDueDate" IS NOT NULL AND "Status" = 'Active'`) — sẵn sàng cho Phân hệ Nhắc lịch.

#### 6. Bảng `PetShareProfiles` (Mã QR Hồ sơ Công khai — Bản nâng cao, kế thừa `BaseEntity`)

- `PetId` (`uuid`, Unique FK → `Pets.Id`, `ON DELETE CASCADE`)
- `ShareToken` (`varchar(64)`, Unique — sinh ngẫu nhiên 192-bit, mã hóa Base64Url)
- `Status` (`varchar(20)`, enum `ShareProfileStatus`, mặc định `ShareProfileStatus.Disabled`)
- `ShowOwnerName` (`boolean`, mặc định `true`)
- `ShowOwnerPhone` (`boolean`, mặc định `false`)
- `ShowCheckupHistory` (`boolean`, mặc định `false` — mặc định chỉ hiện nhóm `VACCINATION` & `DEWORMING`)
- `ViewCount` (`int`, mặc định `0`)
- `LastViewedAt` (`timestamptz`, nullable)
- **Indexes:** `IX_PetShareProfiles_ShareToken` (Unique), `IX_PetShareProfiles_PetId` (Unique).

---

## 4. Đặc tả Chi tiết API

Tất cả API tuân thủ tuyệt đối wrapper `ApiResponse<T>` hiện có của `PetCareVN_BE`.

### 4.1. Nhóm API Danh mục Động (`PetSpecies`, `PetBreeds`, `MedicalRecordTypes`)

#### A. Dành cho App Mobile / User (chỉ trả `Status == Active`, cache Redis)

| Method  | Endpoint                                | Mô tả                                                                                      | Response                                         |
| ------- | --------------------------------------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------ |
| `GET` | `/api/pet-species`                    | Lấy danh sách loài đang `Active` (hỗ trợ `?includeBreeds=true`)                    | `200 OK` (`List<PetSpeciesResponse>`)        |
| `GET` | `/api/pet-species/{speciesId}/breeds` | Lấy danh sách giống đang `Active` thuộc loài đang chọn (hỗ trợ `?keyword=...`) | `200 OK` (`List<PetBreedResponse>`)          |
| `GET` | `/api/medical-record-types`           | Lấy danh sách phân loại mốc y tế đang `Active` (kèm icon, màu badge)              | `200 OK` (`List<MedicalRecordTypeResponse>`) |

#### B. Dành cho Admin (`[Authorize(Roles = "Admin")]`)

| Method                           | Endpoint                                                         | Mô tả                                                                                                          | Response                     |
| -------------------------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | ---------------------------- |
| `GET` / `POST`               | `/api/admin/pet-species`                                       | Xem danh sách (`?status=Active\|Inactive`) / Thêm loài mới                                                  | `200 OK` / `201 Created` |
| `PUT` / `PATCH` / `DELETE` | `/api/admin/pet-species/{speciesId}` *(+ `/status`)*       | Sửa / Đổi `Status` (`Active`/`Inactive`) / Xóa loài (chặn `409` nếu đang có giống tham chiếu) | `200 OK`                   |
| `GET` / `POST`               | `/api/admin/pet-breeds`                                        | Xem danh sách (`?speciesId=&keyword=&status=`) / Thêm giống mới                                            | `200 OK` / `201 Created` |
| `PUT` / `PATCH` / `DELETE` | `/api/admin/pet-breeds/{breedId}` *(+ `/status`)*          | Sửa / Đổi `Status` / Xóa giống (chặn `409` nếu đang có thú cưng tham chiếu)                      | `200 OK`                   |
| `GET` / `POST`               | `/api/admin/medical-record-types`                              | Xem danh sách (`?status=`) / Thêm phân loại mốc y tế mới                                                | `200 OK` / `201 Created` |
| `PUT` / `PATCH` / `DELETE` | `/api/admin/medical-record-types/{typeId}` *(+ `/status`)* | Sửa / Đổi `Status` / Xóa loại (chặn `409` nếu đang có bản ghi y tế tham chiếu)                   | `200 OK`                   |

---

### 4.2. Nhóm API Hồ sơ Thú cưng (`/api/pets` — Yêu cầu Bearer JWT)

| Method     | Endpoint                     | Mô tả                                                                                                   | Response                                  |
| ---------- | ---------------------------- | --------------------------------------------------------------------------------------------------------- | ----------------------------------------- |
| `GET`    | `/api/pets`                | Danh sách thú cưng của user (`Status != Deleted`, lọc được `?status=Active\|Deceased`)         | `200 OK` (`List<PetSummaryResponse>`) |
| `GET`    | `/api/pets/{petId}`        | Chi tiết 1 thú cưng (kèm trạng thái chia sẻ QR)                                                    | `200 OK` (`PetDetailResponse`)        |
| `POST`   | `/api/pets`                | Tạo mới hồ sơ thú cưng                                                                              | `201 Created` (`PetDetailResponse`)   |
| `PUT`    | `/api/pets/{petId}`        | Cập nhật hồ sơ thú cưng                                                                             | `200 OK` (`PetDetailResponse`)        |
| `PATCH`  | `/api/pets/{petId}/status` | Đổi trạng thái thú cưng (`Active` / `Deceased`)                                                 | `200 OK` (`PetDetailResponse`)        |
| `POST`   | `/api/pets/{petId}/avatar` | Tải / thay đổi ảnh đại diện (`multipart/form-data`, field `file`)                              | `200 OK` (`{ avatarUrl }`)            |
| `DELETE` | `/api/pets/{petId}`        | Xóa mềm thú cưng (`Status = Deleted`, `DeletedAt = now`, tự động chuyển QR sang `Disabled`) | `200 OK`                                |

**Request mẫu — `POST /api/pets`:**

```json
{
  "name": "Mochi",
  "breedId": "22222222-2222-2222-2222-222222222222",
  "customBreedName": null,
  "gender": "Female",
  "dateOfBirth": "2025-04-15",
  "estimatedAgeMonths": null,
  "weightKg": 3.4,
  "isNeutered": true,
  "allergies": "Dị ứng thịt gà, nhạy cảm kháng sinh Penicillin",
  "medicalConditions": "Viêm da cơ địa nhẹ mùa nồm"
}
```

> **Validation:** `breedId` bắt buộc tồn tại và có `Status == Active` (cả `Breed` lẫn `Breed.Species`); không nhập đồng thời `dateOfBirth` và `estimatedAgeMonths`; `weightKg` thuộc `(0, 150]`.

---

### 4.3. Nhóm API Sổ Y bạ, Quét OCR & Timeline (`/api/pets/{petId}/medical-records` — Yêu cầu Bearer JWT)

| Method     | Endpoint                                                    | Mô tả                                                                                                                                                      | Response                                              |
| ---------- | ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------- |
| `GET`    | `/api/pets/{petId}/medical-records`                       | Dòng thời gian y tế (`Status == Active`, lọc theo `recordTypeId`, `fromDate`, `toDate`, `keyword`, phân trang)                                | `200 OK` (`PagedResponse<MedicalRecordResponse>`) |
| `GET`    | `/api/pets/{petId}/medical-records/{recordId}`            | Xem chi tiết 1 bản ghi y tế                                                                                                                               | `200 OK` (`MedicalRecordResponse`)                |
| `POST`   | `/api/pets/{petId}/medical-records`                       | Tạo 1 bản ghi y tế                                                                                                                                        | `201 Created` (`MedicalRecordResponse`)           |
| `POST`   | `/api/pets/{petId}/medical-records/ocr-scan`              | **Quét OCR stateless:** nhận ảnh (`multipart/form-data`), gọi AI trích xuất JSON trả về màn hình duyệt (chưa lưu DB)                    | `200 OK` (`OcrExtractResponse`)                   |
| `POST`   | `/api/pets/{petId}/medical-records/batch`                 | **Lưu sau khi duyệt OCR:** nhận danh sách 1..N bản ghi đã kiểm tra + ảnh gốc đính kèm (tùy chọn) → lưu thẳng vào `MedicalRecords` | `201 Created` (`List<MedicalRecordResponse>`)     |
| `PUT`    | `/api/pets/{petId}/medical-records/{recordId}`            | Chỉnh sửa bản ghi y tế                                                                                                                                   | `200 OK` (`MedicalRecordResponse`)                |
| `POST`   | `/api/pets/{petId}/medical-records/{recordId}/attachment` | Đính kèm / thay ảnh chứng từ cho bản ghi                                                                                                              | `200 OK` (`{ attachmentUrl }`)                    |
| `DELETE` | `/api/pets/{petId}/medical-records/{recordId}`            | Xóa mềm bản ghi y tế (`Status = Deleted`, `DeletedAt = now`)                                                                                         | `200 OK`                                            |

**Response mẫu — `POST /api/pets/{petId}/medical-records/ocr-scan`:**

```json
{
  "success": true,
  "statusCode": 200,
  "errorCode": null,
  "message": "Trích xuất thông tin thành công. Vui lòng kiểm tra trước khi lưu.",
  "data": {
    "warnings": [
      "Ngày hẹn tái chủng ở mục 2 hơi mờ, vui lòng kiểm tra lại."
    ],
    "items": [
      {
        "recordTypeId": "33333333-3333-3333-3333-333333333331",
        "recordTypeCode": "VACCINATION",
        "recordTypeName": "Tiêm phòng",
        "title": "Vắc-xin 7 bệnh (Vanguard Plus 5/CV-L)",
        "eventDate": "2026-11-20",
        "nextDueDate": "2027-11-20",
        "clinicName": "Phòng khám Thú y PetPro",
        "veterinarianName": "BS. Nguyễn Văn A",
        "notes": "Lô số: A45291B",
        "confidence": 0.94,
        "lowConfidenceFields": []
      },
      {
        "recordTypeId": "33333333-3333-3333-3333-333333333332",
        "recordTypeCode": "DEWORMING",
        "recordTypeName": "Tẩy giun",
        "title": "NexGard Spectra (3.5 - 7.5kg)",
        "eventDate": "2026-11-20",
        "nextDueDate": "2026-12-20",
        "clinicName": "Phòng khám Thú y PetPro",
        "veterinarianName": null,
        "notes": "Tẩy giun định kỳ hàng tháng",
        "confidence": 0.72,
        "lowConfidenceFields": ["nextDueDate"]
      }
    ]
  },
  "errors": null,
  "timestamp": "2026-12-08T06:40:00Z"
}
```

**Request mẫu — `POST /api/pets/{petId}/medical-records/batch` (`multipart/form-data` hoặc JSON):**

- `itemsJson` *(hoặc JSON body `items`)*: danh sách `1–20` bản ghi người dùng đã duyệt/chỉnh sửa (mỗi mục gồm `recordTypeId`, `title`, `eventDate`, `nextDueDate`, `clinicName`, `veterinarianName`, `notes`).
- `attachmentFile` *(tùy chọn)*: file ảnh gốc sổ tiêm/hóa đơn — nếu gửi kèm, BE upload 1 lần rồi gắn chung `AttachmentUrl` đó cho các bản ghi vừa tạo.

---

### 4.4. Nhóm API Mã QR Hồ sơ Công khai (Bản nâng cao)

#### Quản lý chia sẻ (Yêu cầu Bearer JWT)

| Method   | Endpoint                                       | Mô tả                                                                                                                           | Response                                 |
| -------- | ---------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| `GET`  | `/api/pets/{petId}/share-profile`            | Lấy trạng thái chia sẻ (`Status`) & link QR hiện tại                                                                      | `200 OK` (`PetShareProfileResponse`) |
| `PUT`  | `/api/pets/{petId}/share-profile`            | Đổi `Status` (`Active`/`Disabled`) & cấu hình ẩn/hiện (`showOwnerName`, `showOwnerPhone`, `showCheckupHistory`) | `200 OK` (`PetShareProfileResponse`) |
| `POST` | `/api/pets/{petId}/share-profile/regenerate` | Hủy `ShareToken` cũ, cấp mã QR mới                                                                                         | `200 OK` (`PetShareProfileResponse`) |

#### Truy cập công khai khi quét QR (Public — Không cần JWT)

| Method  | Endpoint                          | Mô tả                                                    | Response                                  |
| ------- | --------------------------------- | ---------------------------------------------------------- | ----------------------------------------- |
| `GET` | `/api/public/pets/{shareToken}` | JSON tóm tắt hồ sơ thú cưng & lịch sử tiêm phòng | `200 OK` (`PublicPetProfileResponse`) |
| `GET` | `/p/{shareToken}`               | Trang HTML tĩnh mobile-friendly render trực tiếp từ BE | `200 OK` (`text/html`)                |

> [!NOTE]
> **Nguyên tắc bảo mật dữ liệu công khai:** Chỉ phục vụ khi `PetShareProfile.Status == Active` và `Pet.Status != Deleted`. Tuyệt đối không trả `UserId`, `PetId`, `Email`, `AttachmentUrl` hóa đơn. Chỉ trả `ownerPhone` khi chủ nuôi bật `ShowOwnerPhone = true`.

### 4.5. Bổ sung Mã lỗi chuẩn (`ApiErrorCodeHelper`)

| HTTP Status       | `errorCode`                     | Trường hợp xảy ra                                                                |
| ----------------- | --------------------------------- | ------------------------------------------------------------------------------------ |
| `400`           | `INVALID_FILE_TYPE`             | Ảnh tải lên không phải JPEG/PNG/WebP hoặc sai magic bytes                      |
| `400`           | `FILE_TOO_LARGE`                | Ảnh vượt quá dung lượng cho phép (`> 5MB`)                                  |
| `400`           | `OCR_NO_DATA_DETECTED`          | Ảnh mờ, không phải sổ tiêm/hóa đơn hoặc AI không đọc được thông tin |
| `404`           | `SPECIES_NOT_FOUND`             | Không tìm thấy loài thú cưng hoặc loài không còn `Active`                |
| `404`           | `BREED_NOT_FOUND`               | Không tìm thấy giống thú cưng hoặc giống không còn `Active`              |
| `404`           | `MEDICAL_RECORD_TYPE_NOT_FOUND` | Không tìm thấy phân loại mốc y tế hoặc loại không còn `Active`          |
| `404`           | `PET_NOT_FOUND`                 | Không tìm thấy thú cưng hoặc không thuộc quyền sở hữu user hiện tại     |
| `404`           | `MEDICAL_RECORD_NOT_FOUND`      | Không tìm thấy bản ghi y tế                                                     |
| `404`           | `SHARE_PROFILE_NOT_FOUND`       | `shareToken` không tồn tại hoặc đang ở trạng thái `Disabled`             |
| `409`           | `CATALOG_IN_USE`                | Admin cố xóa danh mục đang có dữ liệu tham chiếu                             |
| `429`           | `RATE_LIMIT_EXCEEDED`           | Vượt quá giới hạn số lần quét OCR hoặc spam link công khai                 |
| `502` / `503` | `OCR_SERVICE_UNAVAILABLE`       | Dịch vụ AI OCR timeout hoặc tạm gián đoạn                                     |

---

## 5. Thiết kế Kỹ thuật: AI OCR, Lưu trữ Ảnh & Bảo mật

1. **AI OCR (`IMedicalOcrService`):**
   - Gợi ý dùng **Google Gemini API (`gemini-2.5-flash`)** với Structured JSON Output; truyền kèm `speciesName` (VD: `"Chó"` / `"Mèo"`), danh sách `MedicalRecordTypes` có `Status == Active` (Code + Name) và ngày hiện tại để AI suy luận chính xác năm tiêm & phân loại đúng loại mốc y tế.
   - Timeout gọi AI tối đa `25 giây`. Rate limit trên Redis: `10 lượt/giờ`, `30 lượt/ngày` mỗi user.
2. **Lưu trữ Ảnh (`IFileStorageService`):**
   - Kiểm tra magic bytes + giới hạn `<= 5MB`.
   - Hỗ trợ `LocalFileStorageService` cho Development và dễ dàng đổi sang Cloudinary / Cloudflare R2 / Firebase Storage cho Production.
3. **Bảo mật & Caching:**
   - **Chống IDOR:** Mọi API `pets/{petId}/...` bắt buộc kiểm tra `pet.UserId == currentUser.UserId && pet.Status != PetStatus.Deleted` (trả `404 PET_NOT_FOUND` nếu không khớp).
   - **Redis Cache:** Cache 3 danh mục động (`PetSpecies`, `PetBreeds`, `MedicalRecordTypes`, xóa cache khi Admin sửa) và cache `pet:public:{shareToken}` (TTL 5 phút, xóa cache khi chủ nuôi cập nhật hồ sơ hoặc sổ y bạ).
   - Header `X-Robots-Tag: noindex, nofollow` trên `/p/{shareToken}`.

---

## 6. Cấu trúc Triển khai & Lộ trình (5 Giai đoạn)

```text
src/
├── PetCareVN_BE.Domain/
│   ├── Entities/       (PetSpecies, PetBreed, Pet, MedicalRecordType, MedicalRecord, PetShareProfile)
│   └── Enums/          (PetGender, CatalogStatus, PetStatus, RecordStatus, ShareProfileStatus)
├── PetCareVN_BE.Application/
│   ├── DTOs/           (PetCatalog, Pets, MedicalRecordTypes, MedicalRecords, PublicProfile)
│   ├── Interfaces/     (IPetCatalogService, IPetService, IMedicalRecordTypeService, IMedicalRecordService, IPetShareService, IMedicalOcrService, IFileStorageService)
│   └── Services/       (PetCatalogService, PetService, MedicalRecordTypeService, MedicalRecordService, PetShareService)
├── PetCareVN_BE.Infrastructure/
│   ├── Persistence/Configurations/ (PetSpecies, PetBreed, Pet, MedicalRecordType, MedicalRecord, PetShareProfile)
│   └── ExternalServices/           (GeminiOcrService, LocalFileStorageService / Cloud)
└── PetCareVN_BE.API/
    └── Controllers/    (PetCatalogController, AdminPetCatalogController, PetsController, MedicalRecordTypesController, AdminMedicalRecordTypesController, MedicalRecordsController, PublicPetProfilesController)
```

| Giai đoạn        | Phạm vi công việc                                                                                                                                      | Kết quả kiểm thử                                                                |
| ------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| **Phase 1A** | Bảng **`PetSpecies` & `PetBreeds`** + Seed data Chó/Mèo + API User & **Admin CRUD** + Redis cache                                      | Admin thêm/sửa/đổi status/xóa Loài & Giống; App lấy dropdown động         |
| **Phase 1B** | Bảng **`Pets`** + `IFileStorageService` + CRUD **Hồ sơ thú cưng** (`/api/pets`, avatar)                                            | App tạo/sửa/đổi status/xóa thú cưng & đổi ảnh đại diện                 |
| **Phase 2**  | Bảng **`MedicalRecordTypes` & `MedicalRecords`** + Seed 5 loại mặc định + API Admin CRUD loại + CRUD **Lịch sử y tế & Timeline** | Admin quản lý loại mốc y tế; App xem Timeline lọc/tìm kiếm/đính kèm ảnh |
| **Phase 3**  | Tích hợp **AI OCR stateless** (`/ocr-scan` + `/batch`) + Redis Rate Limit                                                                     | App chụp sổ tiêm → xem màn hình duyệt → lưu thẳng vào `MedicalRecords` |
| **Phase 4**  | **Mã QR hồ sơ công khai** (`/share-profile`, `/api/public/pets/{token}`, trang HTML `/p/{token}`)                                         | Quét QR mở ngay thẻ sức khỏe trên trình duyệt                               |
