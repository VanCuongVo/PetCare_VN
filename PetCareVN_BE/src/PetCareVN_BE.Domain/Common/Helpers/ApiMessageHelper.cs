namespace PetCareVN_BE.Domain.Common.Helpers;

public static class ApiMessageHelper
{
    public static class Common
    {
        public const string Success = "Thành công.";
        public const string Created = "Tạo mới thành công.";
        public const string InvalidInput = "Dữ liệu đầu vào không hợp lệ.";
        public const string InvalidValue = "Giá trị không hợp lệ.";
        public const string BadRequest = "Yêu cầu không hợp lệ.";
        public const string BadJsonRequest = "Yêu cầu không hợp lệ hoặc định dạng JSON sai.";
        public const string Unauthorized = "Bạn chưa đăng nhập hoặc phiên đăng nhập đã hết hạn.";
        public const string Forbidden = "Bạn không có quyền truy cập tài nguyên này.";
        public const string NotFound = "Không tìm thấy tài nguyên hoặc đường dẫn API.";
        public const string MethodNotAllowed = "Phương thức HTTP không được hỗ trợ cho đường dẫn này.";
        public const string Conflict = "Dữ liệu bị xung đột.";
        public const string UnsupportedMediaType = "Định dạng Content-Type không được hỗ trợ. Vui lòng dùng application/json.";
        public const string UnprocessableEntity = "Dữ liệu không thể xử lý.";
        public const string TooManyRequests = "Quá nhiều yêu cầu. Vui lòng thử lại sau.";
        public const string RequestCancelled = "Yêu cầu đã bị hủy.";
        public const string InternalServerError = "Đã xảy ra lỗi hệ thống. Vui lòng thử lại sau.";
        public const string HttpError = "Đã xảy ra lỗi trong quá trình xử lý yêu cầu.";
    }

    public static class Auth
    {
        // Success messages
        public const string RegisterSuccess = "Đăng ký tài khoản thành công.";
        public const string LoginSuccess = "Đăng nhập thành công.";
        public const string RefreshTokenSuccess = "Làm mới phiên đăng nhập thành công.";
        public const string LogoutSuccess = "Đăng xuất thành công.";
        public const string ChangePasswordSuccess = "Đổi mật khẩu thành công. Vui lòng đăng nhập lại trên các thiết bị khác.";
        public const string ForgotPasswordSuccess = "Nếu email tồn tại trong hệ thống, mã OTP đặt lại mật khẩu đã được gửi.";
        public const string VerifyOtpSuccess = "Mã OTP hợp lệ.";
        public const string ResetPasswordSuccess = "Đặt lại mật khẩu thành công. Vui lòng đăng nhập bằng mật khẩu mới.";
        public const string GetProfileSuccess = "Lấy thông tin tài khoản thành công.";

        // Error messages
        public const string EmailAlreadyExists = "Email đã được đăng ký.";
        public const string PhoneAlreadyExists = "Số điện thoại đã được đăng ký.";
        public const string InvalidCredentials = "Email hoặc mật khẩu không đúng.";
        public const string AccountDisabled = "Tài khoản đã bị vô hiệu hóa.";
        public const string AccountNotFound = "Không tìm thấy tài khoản.";
        public const string InvalidToken = "Token không hợp lệ.";
        public const string TokenRevoked = "Token đã bị thu hồi hoặc phiên đăng nhập đã đăng xuất. Vui lòng đăng nhập lại.";
        public const string InvalidRefreshToken = "Refresh token không hợp lệ.";
        public const string RefreshTokenRevoked = "Phiên đăng nhập không hợp lệ hoặc đã bị thu hồi. Vui lòng đăng nhập lại.";
        public const string RefreshTokenExpired = "Refresh token đã hết hạn. Vui lòng đăng nhập lại.";
        public const string InvalidCurrentPassword = "Mật khẩu hiện tại không đúng.";
        public const string NewPasswordSameAsOld = "Mật khẩu mới phải khác mật khẩu hiện tại.";
        public const string InvalidOrExpiredOtp = "Mã OTP không hợp lệ hoặc đã hết hạn.";
        public const string OtpMaxAttemptsExceeded = "Bạn đã nhập sai mã OTP quá số lần cho phép. Vui lòng yêu cầu mã mới.";
        public const string IncorrectOtp = "Mã OTP không chính xác.";
        public const string InvalidGoogleToken = "Token đăng nhập Google không hợp lệ hoặc đã hết hạn.";
        public const string GoogleEmailNotVerified = "Email từ tài khoản Google chưa được xác thực.";
        public const string FirebaseNotConfigured = "Hệ thống đăng nhập Google chưa được cấu hình.";
        public const string PasswordLoginNotSupported = "Tài khoản này đăng nhập bằng Google và chưa có mật khẩu. Vui lòng đăng nhập bằng Google hoặc dùng Quên mật khẩu để tạo mật khẩu.";
    }

    public static class Validation
    {
        public const string FullNameRequired = "Họ tên không được để trống.";
        public const string FullNameLength = "Họ tên phải từ 2 đến 100 ký tự.";
        public const string EmailRequired = "Email không được để trống.";
        public const string EmailInvalid = "Định dạng email không hợp lệ.";
        public const string PhoneInvalid = "Số điện thoại không hợp lệ.";
        public const string PasswordRequired = "Mật khẩu không được để trống.";
        public const string PasswordMinLength = "Mật khẩu phải có ít nhất 6 ký tự.";
        public const string ConfirmPasswordRequired = "Xác nhận mật khẩu không được để trống.";
        public const string ConfirmPasswordMismatch = "Mật khẩu xác nhận không khớp.";
        public const string RefreshTokenRequired = "Refresh token không được để trống.";
        public const string CurrentPasswordRequired = "Mật khẩu hiện tại không được để trống.";
        public const string NewPasswordRequired = "Mật khẩu mới không được để trống.";
        public const string NewPasswordMinLength = "Mật khẩu mới phải có ít nhất 6 ký tự.";
        public const string ConfirmNewPasswordRequired = "Xác nhận mật khẩu mới không được để trống.";
        public const string OtpRequired = "Mã OTP không được để trống.";
        public const string OtpInvalidFormat = "Mã OTP phải gồm đúng 6 chữ số.";
        public const string GoogleIdTokenRequired = "ID token Google không được để trống.";
        public const string CodeRequired = "Mã danh mục không được để trống.";
        public const string CodeInvalidFormat = "Mã danh mục chỉ được chứa chữ cái, chữ số và dấu gạch dưới (tối đa 30 ký tự).";
        public const string NameRequired = "Tên không được để trống.";
        public const string NameMaxLength = "Tên tối đa 100 ký tự.";
        public const string SpeciesIdRequired = "Loài thú cưng không được để trống.";
        public const string BreedIdRequired = "Giống thú cưng không được để trống.";
        public const string ColorHexInvalid = "Mã màu Hex không hợp lệ (ví dụ: #22C55E).";
        public const string UrlMaxLength = "Đường dẫn tối đa 500 ký tự.";
        public const string WeightInvalidRange = "Cân nặng phải nằm trong khoảng từ 0.05 đến 150 kg.";
        public const string EstimatedAgeInvalidRange = "Tuổi ước lượng phải từ 0 đến 360 tháng.";
        public const string BirthDateAndEstimatedAgeConflict = "Chỉ được nhập ngày sinh hoặc tuổi ước lượng, không nhập đồng thời cả hai.";
        public const string BirthDateInFuture = "Ngày sinh không được lớn hơn ngày hiện tại.";
        public const string PetStatusTransitionInvalid = "Trạng thái thú cưng chỉ được phép chuyển sang Active hoặc Deceased.";
        public const string FileRequired = "Vui lòng chọn tệp ảnh để tải lên.";
        public const string RecordTypeIdRequired = "Phân loại mốc y tế không được để trống.";
        public const string TitleRequired = "Tiêu đề / tên vắc-xin hoặc thuốc không được để trống.";
        public const string TitleMaxLength = "Tiêu đề tối đa 200 ký tự.";
        public const string EventDateRequired = "Ngày thực hiện không được để trống.";
        public const string NextDueDateBeforeEventDate = "Ngày hẹn tái chủng / tái khám không được nhỏ hơn ngày thực hiện.";
        public const string BatchItemsRequired = "Danh sách bản ghi cần lưu phải có từ 1 đến 20 mục.";
        public const string InvalidItemsJson = "Định dạng JSON danh sách bản ghi (itemsJson) không hợp lệ.";
    }

    public static class Catalog
    {
        public const string GetSpeciesSuccess = "Lấy danh sách loài thú cưng thành công.";
        public const string CreateSpeciesSuccess = "Tạo loài thú cưng thành công.";
        public const string UpdateSpeciesSuccess = "Cập nhật loài thú cưng thành công.";
        public const string UpdateSpeciesStatusSuccess = "Cập nhật trạng thái loài thú cưng thành công.";
        public const string DeleteSpeciesSuccess = "Xóa loài thú cưng thành công.";
        public const string SpeciesNotFound = "Không tìm thấy loài thú cưng.";
        public const string SpeciesInactive = "Loài thú cưng hiện không khả dụng.";
        public const string SpeciesCodeAlreadyExists = "Mã loài thú cưng đã tồn tại.";
        public const string SpeciesNameAlreadyExists = "Tên loài thú cưng đã tồn tại.";
        public const string SpeciesInUse = "Không thể xóa loài thú cưng vì đang có giống thuộc loài này. Vui lòng chuyển trạng thái sang Inactive để ẩn.";

        public const string GetBreedsSuccess = "Lấy danh sách giống thú cưng thành công.";
        public const string CreateBreedSuccess = "Tạo giống thú cưng thành công.";
        public const string UpdateBreedSuccess = "Cập nhật giống thú cưng thành công.";
        public const string UpdateBreedStatusSuccess = "Cập nhật trạng thái giống thú cưng thành công.";
        public const string DeleteBreedSuccess = "Xóa giống thú cưng thành công.";
        public const string BreedNotFound = "Không tìm thấy giống thú cưng.";
        public const string BreedInactive = "Giống thú cưng hiện không khả dụng.";
        public const string BreedNameAlreadyExists = "Tên giống đã tồn tại trong loài này.";
        public const string BreedInUse = "Không thể xóa giống thú cưng vì đang có hồ sơ thú cưng sử dụng. Vui lòng chuyển trạng thái sang Inactive để ẩn.";

        public const string GetRecordTypesSuccess = "Lấy danh sách phân loại mốc y tế thành công.";
        public const string CreateRecordTypeSuccess = "Tạo phân loại mốc y tế thành công.";
        public const string UpdateRecordTypeSuccess = "Cập nhật phân loại mốc y tế thành công.";
        public const string UpdateRecordTypeStatusSuccess = "Cập nhật trạng thái phân loại mốc y tế thành công.";
        public const string DeleteRecordTypeSuccess = "Xóa phân loại mốc y tế thành công.";
        public const string RecordTypeNotFound = "Không tìm thấy phân loại mốc y tế.";
        public const string RecordTypeCodeAlreadyExists = "Mã phân loại mốc y tế đã tồn tại.";
        public const string RecordTypeNameAlreadyExists = "Tên phân loại mốc y tế đã tồn tại.";
        public const string RecordTypeInUse = "Không thể xóa phân loại mốc y tế vì đang có bản ghi sử dụng. Vui lòng chuyển trạng thái sang Inactive để ẩn.";
    }

    public static class Pet
    {
        public const string GetPetsSuccess = "Lấy danh sách thú cưng thành công.";
        public const string GetPetDetailSuccess = "Lấy thông tin chi tiết thú cưng thành công.";
        public const string CreatePetSuccess = "Tạo hồ sơ thú cưng thành công.";
        public const string UpdatePetSuccess = "Cập nhật hồ sơ thú cưng thành công.";
        public const string UpdatePetStatusSuccess = "Cập nhật trạng thái thú cưng thành công.";
        public const string UploadAvatarSuccess = "Cập nhật ảnh đại diện thú cưng thành công.";
        public const string DeletePetSuccess = "Xóa hồ sơ thú cưng thành công.";
        public const string NotFound = "Không tìm thấy hồ sơ thú cưng.";
    }

    public static class File
    {
        public const string InvalidImageType = "Định dạng ảnh không hợp lệ. Chỉ hỗ trợ JPEG, PNG hoặc WebP.";
        public const string FileTooLarge = "Dung lượng ảnh vượt quá giới hạn cho phép (tối đa 5MB).";
        public const string EmptyFile = "Tệp tải lên không có dữ liệu.";
    }

    public static class MedicalRecord
    {
        public const string GetTimelineSuccess = "Lấy lịch sử y tế thành công.";
        public const string GetDetailSuccess = "Lấy chi tiết bản ghi y tế thành công.";
        public const string CreateSuccess = "Thêm bản ghi y tế thành công.";
        public const string BatchCreateSuccess = "Lưu danh sách bản ghi y tế thành công.";
        public const string UpdateSuccess = "Cập nhật bản ghi y tế thành công.";
        public const string UploadAttachmentSuccess = "Cập nhật ảnh chứng từ thành công.";
        public const string DeleteSuccess = "Xóa bản ghi y tế thành công.";
        public const string NotFound = "Không tìm thấy bản ghi y tế.";
    }

    public static class Ocr
    {
        public const string ScanSuccess = "Trích xuất thông tin thành công. Vui lòng kiểm tra trước khi lưu.";
        public const string NoDataDetected = "Không đọc được thông tin tiêm phòng hoặc khám bệnh từ ảnh. Vui lòng chụp rõ hơn hoặc nhập thủ công.";
        public const string ServiceUnavailable = "Dịch vụ AI OCR hiện tạm gián đoạn. Vui lòng thử lại sau hoặc nhập thủ công.";
        public const string NotConfigured = "Dịch vụ AI OCR chưa được cấu hình Gemini API Key.";
        public const string RateLimitExceeded = "Bạn đã vượt quá giới hạn số lượt quét OCR cho phép. Vui lòng thử lại sau.";
    }

    public static class ShareProfile
    {
        public const string GetSuccess = "Lấy cấu hình chia sẻ hồ sơ QR thành công.";
        public const string UpdateSuccess = "Cập nhật cấu hình chia sẻ hồ sơ QR thành công.";
        public const string RegenerateSuccess = "Tạo mã QR mới thành công. Mã QR cũ đã bị vô hiệu hóa.";
        public const string GetPublicSuccess = "Lấy hồ sơ công khai thành công.";
        public const string NotFound = "Hồ sơ chia sẻ không tồn tại hoặc đã bị tắt bởi chủ thú cưng.";
        public const string PublicRateLimitExceeded = "Quá nhiều lượt truy cập hồ sơ công khai. Vui lòng thử lại sau ít phút.";
    }

    public static (string Message, string ErrorCode) ResolveByStatusCode(int statusCode) => statusCode switch
    {
        400 => (Common.BadRequest, ApiErrorCodeHelper.BadRequest),
        401 => (Common.Unauthorized, ApiErrorCodeHelper.Unauthorized),
        403 => (Common.Forbidden, ApiErrorCodeHelper.Forbidden),
        404 => (Common.NotFound, ApiErrorCodeHelper.NotFound),
        405 => (Common.MethodNotAllowed, ApiErrorCodeHelper.MethodNotAllowed),
        409 => (Common.Conflict, ApiErrorCodeHelper.Conflict),
        415 => (Common.UnsupportedMediaType, ApiErrorCodeHelper.UnsupportedMediaType),
        422 => (Common.UnprocessableEntity, ApiErrorCodeHelper.UnprocessableEntity),
        429 => (Common.TooManyRequests, ApiErrorCodeHelper.TooManyRequests),
        499 => (Common.RequestCancelled, ApiErrorCodeHelper.RequestCancelled),
        >= 500 => (Common.InternalServerError, ApiErrorCodeHelper.InternalServerError),
        _ => (Common.HttpError, ApiErrorCodeHelper.HttpError)
    };
}
