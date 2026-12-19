# ĐẶC TẢ CHI TIẾT PHÂN HỆ 3: TIỆN ÍCH TRA CỨU, AI HỖ TRỢ & GÓI LƯỢT SỬ DỤNG

> **Dự án:** PetCare VN (`petcarevn_app` • `PetCareVN_BE` • `petcarevn_admin_web`)  
> **Phiên bản tài liệu:** 2.0 *(Bổ sung AI tra cứu theo Knowledge Base Admin + Hệ thống Gói cước & Mua thêm lượt AI)*  
> **Ngày cập nhật:** 19/12/2026  
> **Kiến trúc áp dụng:** Flutter (Offline-first Cache) + ASP.NET Core 8 + PostgreSQL + Redis + Gemini Vision API

---

## 1. Tổng quan & Mục tiêu

Phân hệ 3 cung cấp bộ công cụ tra cứu nhanh và trợ lý AI cho chủ nuôi thú cưng tại Việt Nam, gồm **3 trụ cột nghiệp vụ**:

1. **Tra cứu thực phẩm & cây trồng độc hại (Offline-first + Knowledge Base động cho AI):**
   - Admin toàn quyền thêm/sửa/xóa/bật-tắt các loại thực phẩm & cây trồng độc hại.
   - Mobile tải đồng bộ về cache để tìm kiếm tức thì **ngay cả khi mất mạng**.
   - **Điểm mới v2.0:** Chính dữ liệu `ToxicityItems` do Admin cấu hình còn đóng vai trò là **nguồn tri thức chuẩn (Knowledge Base / RAG nhẹ)** để Gemini AI tự động tra cứu và bám sát khi trả lời câu hỏi của người dùng.
2. **AI sàng lọc triệu chứng & Hỏi đáp (Symptom Triage & AI Assistant):**
   - Người dùng nhập triệu chứng / câu hỏi (kèm tùy chọn ảnh da/vết thương).
   - AI tự động lấy ngữ cảnh thú cưng (**loài, giống, tuổi, cân nặng, dị ứng, bệnh nền, lịch tiêm**) **+ các mục `ToxicityItems` khớp từ khóa** do Admin cấu hình để đánh giá sơ bộ theo 3 mức: **Xanh / Vàng / Đỏ**.
   - Bắt buộc hiển thị **lưu ý miễn trừ trách nhiệm** trên mọi màn hình.
3. **Hệ thống Gói cước & Mua thêm lượt AI (Giải quyết bài toán hết lượt miễn phí):**
   - Mỗi tài khoản vẫn có lượt miễn phí hàng tháng (**3–5 lượt/tháng**, Admin cấu hình động).
   - **Điểm mới v2.0:** Khi người dùng dùng hết lượt miễn phí, app **không chặn cụt đường** mà hiển thị màn hình **Chọn gói / Mua thêm lượt** (Gói mua lẻ cộng lượt dùng mãi, hoặc Gói tháng PetCare Plus nhiều lượt/không giới hạn).

### 1.1. Phạm vi vai trò

| Vai trò | Quyền hạn chính |
| :--- | :--- |
| **Chủ nuôi (User / Mobile)** | Tra cứu Offline/Online; hỏi AI sàng lọc triệu chứng (có thể hỏi về thực phẩm/cây trồng); xem số dư lượt (Miễn phí tháng + Lượt mua lẻ + Gói đang hoạt động); mua thêm lượt / nâng cấp gói; xem lịch sử sàng lọc & lịch sử đơn hàng. |
| **Quản trị viên (Admin / Web)** | Toàn quyền CRUD `ToxicityItems` (dùng chung cho Offline app & Knowledge Base của AI); cấu hình model/prompt/quota miễn phí tháng; **CRUD các gói `AiPackages`** (giá, số lượt, thời hạn ngày, bật/tắt); duyệt/xác nhận đơn thanh toán `AiPackageOrders` & xem thống kê doanh thu/lượt dùng. |
| **Hệ thống / Gemini AI** | Kiểm tra quyền/lượt sử dụng theo thứ tự ưu tiên → khớp từ khóa `ToxicityItems` từ DB → tiêm ngữ cảnh thú cưng + tri thức Admin vào prompt → trả về JSON cấu trúc chuẩn → trừ đúng 1 lượt khi thành công (không trừ khi lỗi). |

---

## 2. Tính năng 3.1: Tra cứu thực phẩm & cây trồng độc hại (Offline-first & Knowledge Base cho AI)

### 2.1. Yêu cầu chức năng

| Mã YC | Tên chức năng | Mô tả chi tiết |
| :--- | :--- | :--- |
| **TOX-01** | Tìm kiếm nhanh đa ngôn ngữ | Tìm tức thì (debounce ≤ 150ms) theo tên tiếng Việt có dấu, **không dấu**, tên tiếng Anh và tên gọi khác (`aliases`), VD: `socola`, `chocolate`, `nho`, `grape`, `hoa ly`, `lily`, `hành tây`, `onion`, `bơ`, `avocado`. |
| **TOX-02** | Bộ lọc thông minh | Lọc theo **Nhóm** (`Tất cả`, `Thực phẩm`, `Cây trồng`, `Khác`), **Loài** (`Tất cả`, `Chó`, `Mèo`), và **Mức độ** (`An toàn`, `Hạn chế`, `Độc hại`). |
| **TOX-03** | Phân loại 3 mức độ trực quan | • **An toàn** (`SAFE` — Xanh lá `#15803D`)<br>• **Hạn chế** (`CAUTION` — Vàng `#B45309`)<br>• **Độc hại** (`TOXIC` — Đỏ `#DC2626`) |
| **TOX-04** | Chi tiết & Xử trí ban đầu | Tên VN/EN, mức rủi ro **riêng cho Chó và Mèo**, cơ chế gây độc ngắn gọn, triệu chứng thường gặp và **các bước xử trí sơ cứu ban đầu**. |
| **TOX-05** | Hoạt động Offline-first | Đóng gói sẵn `assets/data/toxicity_seed.json`, lưu cache trên máy và đồng bộ tăng dần qua `TOXICITY_DATA_VERSION` mỗi khi có mạng. |
| **TOX-06** | Quản trị động trên Admin Web | Admin toàn quyền thêm/sửa/xóa/bật-tắt `ToxicityItems`; mọi thay đổi tự động tăng `TOXICITY_DATA_VERSION`. |
| **TOX-07** | **AI tự động tra cứu Knowledge Base (Mới v2.0)** | Khi user gửi câu hỏi/triệu chứng cho AI, Backend tự động quét từ khóa trong `ToxicityItems` đang `IsActive = true` (bỏ dấu tiếng Việt, khớp `NameVi`, `NameEn`, `Aliases`) và **chèn các mục liên quan vào Prompt** (VD: user hỏi *"mèo ăn nhầm hoa ly"* → AI nhận đúng nội dung `LILY` do Admin cấu hình, **không tự bịa** và ưu tiên đánh giá theo `CatRiskLevel = TOXIC` → mức **`RED`**). |

### 2.2. Kiến trúc Offline-first & Đồng bộ Knowledge Base cho AI

```mermaid
flowchart LR
    A["Admin Web\n(CRUD ToxicityItems)"] --> B["PetCareVN_BE\n(PostgreSQL + DataVersion)"]
    B -- "GET /api/toxicity/sync" --> C["Mobile App\n(Local Cache Offline)"]
    B -- "Match từ khóa (RAG nhẹ)" --> D["Gemini AI Prompt\n(Tri thức chuẩn Admin)"]
    E["assets/data/toxicity_seed.json"] -. "Lần đầu offline" .-> C
```

**Cơ chế khớp `ToxicityItems` cho AI (Lightweight RAG):**
1. Chuẩn hóa câu hỏi/triệu chứng của user bằng `NormalizeText` (chữ thường, bỏ dấu tiếng Việt).
2. Lấy các bản ghi `ToxicityItems` đang `IsActive = true`.
3. Kiểm tra khớp với `NameVi`, `NameEn` hoặc từng token trong `Aliases` (lấy tối đa **5 mục liên quan nhất** để tiết kiệm token API).
4. Bơm vào khối `THÔNG TIN CHUẨN TỪ HỆ THỐNG (ADMIN KNOWLEDGE BASE)` trong Prompt:
   - Tên VN/EN, mức rủi ro với đúng **loài** của bé cưng (`DogRiskLevel` / `CatRiskLevel`).
   - `Summary`, `ToxicMechanism`, `Symptoms`, `FirstAidSteps`.
5. **Quy tắc an toàn:** Nếu khớp mục có mức rủi ro **`TOXIC`** đúng với loài thú cưng và user diễn đạt nghi ăn phải → **cưỡng chế tối thiểu mức `RED`** (hoặc `YELLOW` nếu chỉ hỏi kiến thức chung chưa ăn phải).

---

## 3. Tính năng 3.2: AI Sàng lọc triệu chứng & Hỏi đáp

| Mã YC | Tên chức năng | Mô tả chi tiết |
| :--- | :--- | :--- |
| **TRI-01** | Chọn thú cưng & ngữ cảnh tự động | Tự đính kèm loài, giống, tuổi, cân nặng, triệt sản, dị ứng, bệnh nền, lịch tiêm/tẩy giun gần nhất. |
| **TRI-02** | Hỏi tự do + Thực phẩm/Cây trồng | Hỗ trợ cả mô tả triệu chứng (*"bỏ ăn, nôn vàng"*) lẫn hỏi đáp liên quan thực phẩm/cây trồng (*"chó ăn bơ được không?"*, *"mèo liếm phấn hoa ly phải làm sao?"*). |
| **TRI-03** | Đính kèm ảnh (tùy chọn) | Chụp Camera hoặc chọn Thư viện (`JPEG / PNG / WebP`, kiểm tra magic bytes, nén 1280px). |
| **TRI-04** | Đánh giá 3 mức | **Xanh (`GREEN`)** theo dõi tại nhà • **Vàng (`YELLOW`)** nên khám trong 24h • **Đỏ (`RED`)** cần đi cấp cứu ngay. |
| **TRI-05** | Miễn trừ trách nhiệm bắt buộc | Luôn hiển thị cố định trên form nhập và kết quả: *"Kết quả phân tích bởi AI chỉ mang tính chất tham khảo sơ bộ, không thay thế chẩn đoán hay chỉ định điều trị của bác sĩ thú y."* |
| **TRI-06** | Tham chiếu `ToxicityItems` | Trả thêm mảng `matchedToxicityItems` (nếu có) để Mobile gắn thẻ **mở nhanh chi tiết sơ cứu Offline** ngay dưới câu trả lời AI. |
| **TRI-07** | Guardrail an toàn | Không kê đơn liều thuốc; chặn ảnh không liên quan; không trừ lượt nếu AI lỗi/timeout hoặc ảnh không hợp lệ. |
| **TRI-08** | Lịch sử sàng lọc | Lưu lại để xem lại hoặc đưa bác sĩ thú y tham khảo khi khám. |

---

## 4. Tính năng 3.3: Gói cước & Mua thêm lượt AI (Mới v2.0)

### 4.1. Tại sao cần gói cước?
Chỉ đếm giới hạn `3–5 lượt/tháng` sẽ khiến người dùng **bị chặn cứng** khi hết lượt (kể cả lúc khẩn cấp ban đêm). Hệ thống gói cước giúp:
- Người dùng **luôn có cách mua thêm lượt tức thì** khi cần.
- Chủ hệ thống **bù đắp và kiểm soát chi phí Gemini API** rõ ràng, minh bạch.

### 4.2. Các loại gói mặc định (Admin toàn quyền sửa/thêm/xóa)

| Mã gói | Tên gói | Loại (`PackageType`) | Giá gợi ý (VND) | Quyền lợi | Thời hạn |
| :--- | :--- | :--- | ---: | :--- | :--- |
| `FREE_MONTHLY` | Gói Miễn phí | `FREE` | `0 đ` | `5 lượt / tháng` (cấu hình 3–5 trong Admin) | Reset ngày 01 hàng tháng |
| `PACK_10` | Gói Mua lẻ +10 lượt | `CREDIT_PACK` | `29.000 đ` | `+10 lượt` AI Sàng lọc | **Không hết hạn** (cộng dồn) |
| `PACK_30` | Gói Mua lẻ +30 lượt | `CREDIT_PACK` | `69.000 đ` | `+30 lượt` AI Sàng lọc | **Không hết hạn** (cộng dồn) |
| `PLUS_MONTHLY` | PetCare Plus (1 tháng) | `SUBSCRIPTION` | `49.000 đ` | `50 lượt / tháng` (hoặc Không giới hạn) + ưu tiên tốc độ | `30 ngày` |
| `PLUS_YEARLY` | PetCare Plus (1 năm) | `SUBSCRIPTION` | `490.000 đ` | `50 lượt / tháng` + tiết kiệm ~17% | `365 ngày` |

### 4.3. Thứ tự kiểm tra & trừ lượt (Bắt buộc)

Mỗi khi user gọi `POST /api/pets/{petId}/symptom-triage`:

```mermaid
flowchart TD
    S["Nhận yêu cầu AI"] --> A{"Có Gói SUBSCRIPTION\nđang còn hạn & còn lượt?"}
    A -- "Có" --> U1["Gọi AI → Thành công:\nTrừ SubscriptionUsedCount (hoặc unlimited)"]
    A -- "Không" --> B{"Còn lượt MIỄN PHÍ\ntrong tháng hiện tại?"}
    B -- "Có" --> U2["Gọi AI → Thành công:\nTăng AiFeatureUsages.UsedCount (+1)"]
    B -- "Không" --> C{"Còn LƯỢT MUA LẺ\n(UserAiWallets.BonusCredits > 0)?"}
    C -- "Có" --> U3["Gọi AI → Thành công:\nTrừ BonusCredits (-1)"]
    C -- "Không" --> X["Trả HTTP 429 QUOTA_EXCEEDED\n+ gợi ý danh sách AiPackages"]
```

- **Nguyên tắc vàng:** **Chỉ trừ lượt SAU KHI Gemini AI trả về kết quả hợp lệ**. Nếu Gemini lỗi (`5xx`/timeout) hoặc ảnh bị từ chối (`TRIAGE_IRRELEVANT_IMAGE`) → **không trừ bất kỳ nguồn lượt nào**.
- **Chống trừ âm / race condition:** Cập nhật số dư lượt trong DB Transaction (hoặc atomic `UPDATE ... WHERE "BonusCredits" > 0`).

### 4.4. Luồng thanh toán mua gói (MVP → Mở rộng)
1. User bấm **Mua gói** trên Mobile → gọi `POST /api/ai-packages/orders` tạo đơn trạng thái `PENDING` (kèm mã đơn duy nhất `PCV-YYYYMMDD-XXXX` và thông tin **VietQR** chuyển khoản).
2. **Giai đoạn MVP (đồ án/demo):**
   - Hỗ trợ **Admin xác nhận thanh toán** trên Admin Web (`PATCH /api/admin/ai-orders/{id}/approve`) → hệ thống tự động cộng lượt / kích hoạt gói **idempotent** (chỉ cộng đúng 1 lần dù bấm lại).
3. **Giai đoạn Production:**
   - Gắn Webhook **PayOS / VNPay / MoMo / SePay** (tự động đối soát mã đơn `PCV-...`) hoặc **Google Play Billing / App Store IAP** cho mobile store.
4. Đơn `EXPIRED` / `CANCELLED` (quá hạn 24h chưa thanh toán) không cộng lượt.

---

## 5. Thiết kế Cơ sở dữ liệu (PostgreSQL)

### 5.1. Sơ đồ quan hệ (ERD)

```mermaid
erDiagram
    Users ||--o{ SymptomTriageRecords : "submits"
    Pets ||--o{ SymptomTriageRecords : "about"
    Users ||--o{ AiFeatureUsages : "monthly_free_quota"
    Users ||--|| UserAiWallets : "bonus_credits"
    Users ||--o{ UserAiSubscriptions : "active_plan"
    AiPackages ||--o{ UserAiSubscriptions : "defines"
    Users ||--o{ AiPackageOrders : "places"
    AiPackages ||--o{ AiPackageOrders : "purchases"
    ToxicityItems {
        uuid Id PK
        varchar Code UK
        varchar NameVi
        varchar NameEn
        varchar Aliases
        varchar Category
        varchar DogRiskLevel
        varchar CatRiskLevel
        varchar Summary
        text ToxicMechanism
        text Symptoms
        text FirstAidSteps
        int DisplayOrder
        bool IsActive
    }
    AiPackages {
        uuid Id PK
        varchar Code UK
        varchar Name
        varchar PackageType
        decimal PriceVnd
        int CreditsAmount
        int DurationDays
        bool IsUnlimited
        varchar Description
        int DisplayOrder
        bool IsActive
    }
    UserAiWallets {
        uuid Id PK
        uuid UserId UK
        int BonusCredits
        int TotalPurchasedCredits
        timestamptz UpdatedAt
    }
    UserAiSubscriptions {
        uuid Id PK
        uuid UserId FK
        uuid PackageId FK
        timestamptz StartAt
        timestamptz EndAt
        int MonthlyLimit
        int UsedInPeriod
        bool IsUnlimited
        varchar Status
    }
    AiPackageOrders {
        uuid Id PK
        varchar OrderCode UK
        uuid UserId FK
        uuid PackageId FK
        decimal AmountVnd
        varchar PaymentMethod
        varchar Status
        varchar ExternalTxnId
        timestamptz PaidAt
        timestamptz ExpiresAt
    }
```

### 5.2. Bảng mới cần bổ sung so với v1.0
1. **`AiPackages`**: Danh mục gói cước động do Admin quản lý (`FREE`, `CREDIT_PACK`, `SUBSCRIPTION`).
2. **`UserAiWallets`**: Ví lượt mua lẻ không hết hạn (`BonusCredits`, `TotalPurchasedCredits`).
3. **`UserAiSubscriptions`**: Quản lý gói tháng/năm đang hiệu lực của từng user (`StartAt`, `EndAt`, `MonthlyLimit`, `UsedInPeriod`, `IsUnlimited`, `Status`: `ACTIVE | EXPIRED | CANCELLED`).
4. **`AiPackageOrders`**: Đơn hàng mua gói/lượt (`OrderCode`, `AmountVnd`, `PaymentMethod`: `VIETQR | MOMO | VNPAY | IAP`, `Status`: `PENDING | PAID | CANCELLED | EXPIRED`, `ExternalTxnId`, `PaidAt`).
5. **Bổ sung cột tùy chọn trên `SymptomTriageRecords`:**
   - `MatchedToxicityCodesJson` (`jsonb`): danh sách mã `ToxicityItems` mà AI đã tham chiếu khi trả lời.
   - `QuotaSource` (`varchar(20)`): `'FREE_MONTHLY' | 'BONUS_CREDIT' | 'SUBSCRIPTION'` để đối soát chi phí.

---

## 6. Thiết kế API (`PetCareVN_BE`)

### 6.1. Tra cứu Thực phẩm & Cây trồng (giữ nguyên + hỗ trợ AI RAG)
- `GET /api/toxicity/sync?clientVersion={int}` (Public/Auth)
- `GET /api/toxicity?q=&category=&species=&riskLevel=` (Public/Auth)
- `GET / POST / PUT / PATCH toggle-active / DELETE` tại `/api/admin/toxicity` (Admin)

### 6.2. AI Sàng lọc triệu chứng & Ví lượt
| Method | Endpoint | Quyền | Mô tả |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/symptom-triage/quota` | Auth | Trả tổng hợp **Free tháng còn lại + BonusCredits mua lẻ + Gói Subscription đang dùng + Tổng lượt khả dụng** |
| `POST` | `/api/pets/{petId}/symptom-triage` | Auth | Tự khớp `ToxicityItems` từ DB → tiêm vào Gemini prompt → trả kết quả + `matchedToxicityItems` + `quotaSource` |
| `GET` | `/api/pets/{petId}/symptom-triage` | Auth | Lịch sử sàng lọc |

**Response mẫu `GET /api/symptom-triage/quota` (v2.0):**
```json
{
  "success": true,
  "data": {
    "periodKey": "2026-12",
    "freeUsedCount": 5,
    "freeMonthlyLimit": 5,
    "freeRemaining": 0,
    "bonusCredits": 10,
    "activeSubscription": null,
    "totalAvailableCredits": 10,
    "isUnlimited": false,
    "resetDate": "2027-01-01"
  }
}
```

### 6.3. Gói cước & Đơn mua lượt AI
| Method | Endpoint | Quyền | Mô tả |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/ai-packages` | Auth / Public | Danh sách gói đang mở bán (`IsActive = true`) |
| `POST` | `/api/ai-packages/orders` | Auth | Tạo đơn mua gói (`PENDING` + mã `PCV-...` + nội dung QR) |
| `GET` | `/api/ai-packages/orders/me` | Auth | Lịch sử đơn mua gói của user |
| `POST` | `/api/payments/webhook/{provider}` | Public (verify chữ ký) | Webhook tự động xác nhận thanh toán & cộng lượt |
| `GET / POST / PUT / PATCH toggle-active / DELETE` | `/api/admin/ai-packages` | Admin | Quản lý danh mục gói cước |
| `GET` | `/api/admin/ai-orders?status=` | Admin | Danh sách đơn mua gói |
| `PATCH` | `/api/admin/ai-orders/{id}/approve` | Admin | Xác nhận đã thanh toán & cộng lượt/kích hoạt gói (idempotent) |
| `PATCH` | `/api/admin/ai-orders/{id}/cancel` | Admin | Hủy đơn chưa thanh toán |

---

## 7. Prompt Gemini AI (v2.0 — Có chèn `ToxicityItems` Admin)

```text
Bạn là trợ lý AI sàng lọc triệu chứng sơ bộ cho thú cưng tại Việt Nam.
Thông tin thú cưng:
- Loài: {speciesName} | Giống: {breedName} | Giới tính: {gender}
- Tuổi: {ageSummary} | Cân nặng: {weightKg} kg | Triệt sản: {isNeutered}
- Dị ứng: {allergies} | Bệnh nền: {medicalConditions}
- Lịch sử y tế gần nhất: {recentMedicalSummary}

THÔNG TIN CHUẨN TỪ HỆ THỐNG (DO ADMIN CẤU HÌNH — BẮT BUỘC ƯU TIÊN THAM CHIẾU):
{matchedToxicityKnowledgeBlock}
(Nếu trống, đánh giá theo kiến thức thú y an toàn.)

Câu hỏi / Triệu chứng chủ nuôi mô tả:
"{symptomsText}"

Yêu cầu bắt buộc:
1. Nếu có mục trong "THÔNG TIN CHUẨN TỪ HỆ THỐNG", phải dựa trực tiếp vào mức rủi ro đúng loài của bé cưng và các bước xử trí ban đầu ở đó.
2. Phân loại đúng 1 trong 3 mức: GREEN (theo dõi tại nhà), YELLOW (khám trong 24h), RED (cấp cứu ngay).
3. Không kê đơn thuốc, không đề xuất thuốc của người (Paracetamol, Ibuprofen...).
4. Trả về JSON đúng schema bằng tiếng Việt ngắn gọn, rõ ràng.
```

---

## 8. Thiết kế Giao diện (Mobile & Admin Web)

### 8.1. Mobile App (`petcarevn_app`)
- **Màn hình `SymptomTriageScreen`:**
  - Hiển thị gộp số lượt rõ ràng: VD `Còn 2 free + 10 lượt mua lẻ` hoặc `Gói Plus • Không giới hạn`.
  - Khi hết toàn bộ lượt (`totalAvailableCredits == 0` và không `isUnlimited`): thay nút gửi bằng nút **"Hết lượt miễn phí • Mua thêm lượt ngay"** mở màn `AiPackagesScreen`.
  - Dưới thẻ kết quả AI: nếu `matchedToxicityItems` khác rỗng, hiển thị chip **"Xem hướng dẫn sơ cứu chi tiết (Offline)"** bấm mở thẳng chi tiết mục `ToxicityItem`.
- **Màn hình mới `AiPackagesScreen` (Gói cước & Ví lượt):**
  - Thẻ **Ví lượt của bạn** (Miễn phí tháng, Lượt mua lẻ không hết hạn, Gói Plus đang hoạt động).
  - Danh sách gói `CREDIT_PACK` & `SUBSCRIPTION` (nổi bật gói khuyên dùng).
  - Màn hình thanh toán **VietQR / mã đơn `PCV-...`** + nút kiểm tra trạng thái đơn & lịch sử mua.

### 8.2. Admin Web (`petcarevn_admin_web`)
- **`ToxicityItemsPage`:** Đã có — bổ sung ghi chú *"Dữ liệu này được đồng bộ Offline cho Mobile VÀ dùng trực tiếp làm Knowledge Base cho Gemini AI."*
- **Trang mới `AiPackagesPage`:** CRUD gói cước (mã, tên, loại gói, giá VND, số lượt, thời hạn ngày, không giới hạn, bật/tắt).
- **Trang mới `AiOrdersPage`:** Lọc đơn `PENDING / PAID / CANCELLED`, bấm **Duyệt & Cộng lượt** cho đơn chuyển khoản VietQR.

---

## 9. Tiêu chí nghiệm thu (Acceptance Criteria v2.0)

- [ ] **Offline-first:** Tắt mạng trên máy ảo vẫn tìm kiếm được thực phẩm/cây trồng tức thì.
- [ ] **AI dựa vào dữ liệu Admin (`ToxicityItems`):** Admin thêm 1 cây trồng độc mới (VD: `Cây vạn tuế — Sago Palm`, `CatRiskLevel = TOXIC`) → user hỏi AI *"mèo nhà em cắn lá vạn tuế"* → AI trả về mức **`RED`**, trích đúng hướng dẫn sơ cứu Admin đã nhập và trả kèm `matchedToxicityItems`.
- [ ] **Trừ lượt đúng thứ tự:** Hết lượt miễn phí tháng → tự chuyển sang trừ `BonusCredits` (hoặc dùng `Subscription`) — không lỗi khi vẫn còn lượt mua.
- [ ] **Không trừ lượt khi lỗi:** Gemini timeout/403/503 hoặc ảnh sai loại → số lượt không đổi.
- [ ] **Hết lượt vẫn có lối ra:** Khi cả Free và Bonus đều = 0 → hiển thị nút **Mua thêm lượt** chuyển sang `AiPackagesScreen`.
- [ ] **Cộng lượt Idempotent:** Bấm duyệt 1 đơn hàng `PAID` 2 lần liên tiếp chỉ cộng lượt **đúng 1 lần**.
- [ ] **Miễn trừ trách nhiệm:** Luôn hiển thị trên form nhập và kết quả AI.
