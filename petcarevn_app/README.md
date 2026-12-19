# PetCare VN 🐾

Hệ sinh thái quản lý hồ sơ sức khỏe, sổ tiêm chủng thông minh bằng AI và tiện ích chăm sóc thú cưng toàn diện dành cho chủ nuôi tại Việt Nam.

---

## 1. Cấu trúc hệ thống

| Dự án | Thư mục | Công nghệ chính | Vai trò |
| :--- | :--- | :--- | :--- |
| **Mobile App** | `petcarevn_app` | Flutter (Dart), `flutter_local_notifications`, `image_picker`, `url_launcher`, `shared_preferences` | Ứng dụng cho chủ nuôi thú cưng |
| **Backend API** | `PetCareVN_BE` | ASP.NET Core 8, PostgreSQL, Redis, Gemini Vision API, VNPay Sandbox | API, lưu trữ, AI OCR, AI Sàng lọc, Thanh toán |
| **Admin Web** | `petcarevn_admin_web` | React, Vite, TypeScript | Cổng quản trị danh mục, AI, gói cước, đơn hàng & người dùng |

---

## 2. Các tính năng đã hoàn thiện

### Mobile App (`petcarevn_app`)
- **Xác thực & Tài khoản:** Đăng nhập/Đăng ký, Google Sign-In, Quên mật khẩu OTP, Đổi mật khẩu, tự động làm mới JWT.
- **Trang chủ (`HomeScreen`):**
  - Carousel banner thương hiệu tương tác (mở nhanh Quét sổ, Hộ chiếu, Lịch tiêm).
  - Thẻ sức khỏe thú cưng hiển thị **ảnh đại diện thật (`avatarUrl`)**.
  - 2 lối tắt nhanh: **Tra cứu độc hại (Offline)** và **AI Sàng lọc triệu chứng**.
- **Hồ sơ / Hộ chiếu thú cưng (`PassportScreen`):**
  - Quản lý nhiều thú cưng (Chó / Mèo / Loài khác), cập nhật cân nặng & thông tin nhận dạng.
  - **Chỉnh sửa hồ sơ & tải ảnh đại diện thú cưng**.
  - Xem chi tiết từng mũi tiêm/lần khám kèm **ảnh sổ tiêm đính kèm** và xóa bản ghi.
- **Quét sổ tiêm AI OCR (Gemini):**
  - Chụp trực tiếp bằng Camera hoặc chọn ảnh từ Thư viện.
  - Backend tự kiểm tra **loại ảnh hợp lệ** theo cấu hình Admin (`OcrDocumentCategories`) trước khi trích xuất tên vắc-xin, số lô, ngày tiêm, ngày hẹn, phòng khám và bác sĩ.
- **Đánh dấu đã tiêm & Nhắc lịch thật trên thiết bị:**
  - Trạng thái hoàn thành lưu trực tiếp xuống PostgreSQL (`PATCH .../toggle-complete`), reload app không bị mất.
  - Thông báo máy cục bộ lúc **08:00 sáng** (nhắc trước **7 ngày**, trước **3 ngày**, và **đúng ngày hẹn** — bắn ngay nếu đã quá 08:00).
  - **Tự động lặp lịch tẩy giun (+3 tháng)** khi đánh dấu hoàn thành.
  - Lưu trạng thái công tắc qua `SharedPreferences` + nút **Gửi thông báo thử ngay**.
- **Tra cứu thực phẩm & cây trồng độc hại (Offline-first):**
  - Đóng gói sẵn dữ liệu seed (`assets/data/toxicity_seed.json`), tìm kiếm tiếng Việt có dấu / không dấu / tiếng Anh tức thì **không cần mạng**.
  - Phân loại **An toàn / Hạn chế / Độc hại** riêng cho Chó & Mèo + hướng dẫn xử trí ban đầu.
- **AI Sàng lọc triệu chứng (`SymptomTriageScreen`):**
  - Nhập triệu chứng + chọn chip gợi ý + đính kèm ảnh da/vết thương.
  - Tự động lấy ngữ cảnh thú cưng & tham chiếu dữ liệu **`ToxicityItems`** do Admin cấu hình (RAG nhẹ).
  - Trả kết quả 3 mức **Xanh / Vàng / Đỏ**, luôn hiển thị **miễn trừ trách nhiệm**.
- **Ví lượt AI & Thanh toán (`AiPackagesScreen`):**
  - Dùng chung 1 ví lượt cho cả **Quét sổ tiêm OCR** và **AI Sàng lọc triệu chứng**.
  - Hỗ trợ **VNPay Sandbox** (HMAC-SHA512 tự động cộng lượt) và **VietQR** (Admin duyệt thủ công).

### Admin Web (`petcarevn_admin_web`)
- Đăng nhập riêng cho Quản trị viên (`admin@petcare.vn` / `123456`).
- **Tổng quan hệ thống (Dashboard):** Số liệu thời gian thực (người dùng, thú cưng, mốc y tế, doanh thu, phân bố Xanh/Vàng/Đỏ, đơn hàng gần đây, người dùng mới nhất).
- **Danh mục hệ thống:** Quản lý động Loài & Giống thú cưng, Phân loại mốc y tế.
- **Cấu hình AI & OCR:** Quản lý model/API key/ngưỡng tin cậy quét sổ (`OcrConfigPage`), phân loại ảnh được phép/bị chặn (`OcrDocCategoriesPage`), cấu hình quota miễn phí tháng (`SymptomTriageConfigPage`).
- **Tra cứu & Gói cước:** CRUD Thực phẩm & Cây trồng độc hại (tự đồng bộ Offline cho Mobile & làm nguồn tri thức cho AI), quản lý Gói cước & duyệt Đơn mua gói AI.
- **Quản lý Tài khoản:** Tìm kiếm, lọc, khóa/mở khóa và phân quyền tài khoản **Chủ nuôi (`User`)**.

---

## 3. Cách chạy nhanh

### 1) Backend (`PetCareVN_BE`)
```powershell
cd D:\Mobile\SRC\PetCareVN_BE\src\PetCareVN_BE.API
dotnet run
```
- API chạy mặc định tại `http://localhost:5050` (Swagger: `http://localhost:5050/swagger`).
- Database PostgreSQL Development: `petcarevn_dev` (`localhost:5432`).

### 2) Admin Web (`petcarevn_admin_web`)
```powershell
cd D:\Mobile\SRC\petcarevn_admin_web
npm install
npm run dev
```

### 3) Mobile App (`petcarevn_app`)
```powershell
cd D:\Mobile\SRC\petcarevn_app
flutter pub get
flutter run
```
- Trên **Android Emulator**, app gọi Backend qua `http://10.0.2.2:5050`.

---

## 4. Kiểm thử & Chất lượng
- **Backend:** `dotnet build` → 0 Error, 0 Warning.
- **Admin Web:** `npm run build` (`tsc -b && vite build`) → Build sạch.
- **Mobile:** `flutter analyze` → No issues found! • `flutter test` → 10/10 passed.

---

## 5. Tài liệu liên quan
- Đặc tả chi tiết Phân hệ 3 (v2.0): `PetCareVN_BE/docs/DAC_TA_PHAN_HE_3_TRA_CUU_VA_AI_HO_TRO.md`
