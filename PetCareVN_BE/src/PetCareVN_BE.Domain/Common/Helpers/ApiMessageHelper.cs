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
