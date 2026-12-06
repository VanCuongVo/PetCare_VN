import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/auth_models.dart';
import '../services/auth_api_service.dart';

/// Reactive authentication state store connecting the Flutter app to `PetCareVN_BE`.
class AuthStore extends ChangeNotifier {
  AuthStore({
    AuthApiService? apiService,
    AuthSession? initialSession,
    bool initialGuestMode = false,
  }) : _api = apiService ?? AuthApiService(),
       _session = initialSession,
       _isGuestMode = initialGuestMode;

  final AuthApiService _api;

  AuthSession? _session;
  bool _isGuestMode;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

  AuthApiService get api => _api;
  AuthSession? get session => _session;
  UserProfile? get currentUser => _session?.user;
  bool get isAuthenticated => _session != null;
  bool get isGuestMode => _isGuestMode;
  bool get canAccessApp => isAuthenticated || _isGuestMode;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, List<String>> get fieldErrors => _fieldErrors;
  String get baseUrl => _api.baseUrl;

  String get displayName => currentUser?.fullName.isNotEmpty == true
      ? currentUser!.fullName
      : 'Minh Anh';

  void updateBaseUrl(String newBaseUrl) {
    final trimmed = newBaseUrl.trim();
    if (trimmed.isEmpty) return;
    _api.updateBaseUrl(trimmed);
    notifyListeners();
  }

  void clearErrors() {
    if (_errorMessage == null && _fieldErrors.isEmpty) return;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  String? fieldError(String key) {
    final list = _fieldErrors[key.toLowerCase()];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  void continueAsGuest() {
    _isGuestMode = true;
    clearErrors();
    notifyListeners();
  }

  void openAuthScreen() {
    _isGuestMode = false;
    clearErrors();
    notifyListeners();
  }

  /// Calls `POST /api/auth/login`.
  Future<bool> login({required String email, required String password}) async {
    return _run(() async {
      final res = await _api.login(
        LoginPayload(
          email: email,
          password: password,
          deviceInfo: ApiConfig.deviceInfo,
        ),
      );
      if (res.data == null) {
        throw const ApiException(
          message: 'Phản hồi đăng nhập không hợp lệ từ máy chủ.',
        );
      }
      _session = res.data;
      _isGuestMode = false;
    });
  }

  /// Calls `POST /api/auth/register`.
  Future<String?> register({
    required String fullName,
    required String email,
    String? phoneNumber,
    required String password,
    required String confirmPassword,
  }) async {
    String? successMessage;
    final ok = await _run(() async {
      final res = await _api.register(
        RegisterPayload(
          fullName: fullName,
          email: email,
          phoneNumber: phoneNumber,
          password: password,
          confirmPassword: confirmPassword,
        ),
      );
      successMessage =
          res.message.isNotEmpty ? res.message : 'Đăng ký tài khoản thành công.';
    });
    return ok ? successMessage : null;
  }

  /// Calls `POST /api/auth/google-login`.
  Future<bool> loginWithGoogle({required String idToken}) async {
    return _run(() async {
      final res = await _api.googleLogin(
        GoogleLoginPayload(
          idToken: idToken,
          deviceInfo: ApiConfig.deviceInfo,
        ),
      );
      if (res.data == null) {
        throw const ApiException(
          message: 'Phản hồi đăng nhập Google không hợp lệ.',
        );
      }
      _session = res.data;
      _isGuestMode = false;
    });
  }

  /// Calls `POST /api/auth/refresh-token` and updates the active session.
  Future<bool> refreshSession() async {
    final currentRefresh = _session?.refreshToken;
    if (currentRefresh == null || currentRefresh.isEmpty) return false;
    try {
      final res = await _api.refreshToken(
        RefreshTokenPayload(
          refreshToken: currentRefresh,
          deviceInfo: ApiConfig.deviceInfo,
        ),
      );
      if (res.data == null) return false;
      _session = res.data;
      notifyListeners();
      return true;
    } on ApiException {
      _session = null;
      notifyListeners();
      return false;
    }
  }

  /// Calls `GET /api/auth/me` with automatic 401 token refresh retry.
  Future<bool> fetchProfile() async {
    if (_session == null) return false;
    return _run(() async {
      final profile = await _executeAuthenticated(
        (token) => _api.getProfile(accessToken: token),
      );
      if (profile.data != null && _session != null) {
        _session = _session!.copyWith(user: profile.data);
      }
    });
  }

  /// Calls `POST /api/auth/change-password` with automatic 401 refresh retry.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    if (_session == null) return null;
    String? msg;
    final ok = await _run(() async {
      final res = await _executeAuthenticated(
        (token) => _api.changePassword(
          accessToken: token,
          payload: ChangePasswordPayload(
            currentPassword: currentPassword,
            newPassword: newPassword,
            confirmNewPassword: confirmNewPassword,
          ),
        ),
      );
      msg = res.message.isNotEmpty ? res.message : 'Đổi mật khẩu thành công.';
    });
    return ok ? msg : null;
  }

  /// Calls `POST /api/auth/forgot-password`.
  Future<String?> forgotPassword({required String email}) async {
    String? msg;
    final ok = await _run(() async {
      final res = await _api.forgotPassword(
        ForgotPasswordPayload(email: email),
      );
      msg = res.message.isNotEmpty
          ? res.message
          : 'Đã gửi mã OTP đặt lại mật khẩu tới email của bạn.';
    });
    return ok ? msg : null;
  }

  /// Calls `POST /api/auth/verify-otp`.
  Future<String?> verifyOtp({required String email, required String otp}) async {
    String? msg;
    final ok = await _run(() async {
      final res = await _api.verifyOtp(
        VerifyOtpPayload(email: email, otp: otp),
      );
      msg = res.message.isNotEmpty ? res.message : 'Mã OTP hợp lệ.';
    });
    return ok ? msg : null;
  }

  /// Calls `POST /api/auth/reset-password`.
  Future<String?> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    String? msg;
    final ok = await _run(() async {
      final res = await _api.resetPassword(
        ResetPasswordPayload(
          email: email,
          otp: otp,
          newPassword: newPassword,
          confirmNewPassword: confirmNewPassword,
        ),
      );
      msg = res.message.isNotEmpty
          ? res.message
          : 'Đặt lại mật khẩu thành công. Bạn có thể đăng nhập ngay.';
    });
    return ok ? msg : null;
  }

  /// Calls `POST /api/auth/logout` and clears the local session.
  Future<void> logout({bool logoutAllDevices = false}) async {
    final activeSession = _session;
    _isLoading = true;
    notifyListeners();
    try {
      if (activeSession != null) {
        await _api.logout(
          accessToken: activeSession.accessToken,
          payload: LogoutPayload(
            refreshToken: activeSession.refreshToken,
            logoutAllDevices: logoutAllDevices,
          ),
        );
      }
    } catch (_) {
      // Clear local session even if server logout fails or token already expired.
    } finally {
      _session = null;
      _isGuestMode = false;
      _isLoading = false;
      _errorMessage = null;
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  /// Runs an authenticated request; if it returns HTTP 401, attempts token
  /// refresh via `/api/auth/refresh-token` and retries once.
  Future<ApiResponse<T>> _executeAuthenticated<T>(
    Future<ApiResponse<T>> Function(String accessToken) request,
  ) async {
    if (_session == null) {
      throw const ApiException(
        message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        statusCode: 401,
      );
    }

    if (_session!.isAccessTokenExpired) {
      await refreshSession();
      if (_session == null) {
        throw const ApiException(
          message: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
          statusCode: 401,
        );
      }
    }

    try {
      return await request(_session!.accessToken);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        final refreshed = await refreshSession();
        if (refreshed && _session != null) {
          return await request(_session!.accessToken);
        }
      }
      rethrow;
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      await action();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return false;
    } catch (e) {
      _errorMessage = 'Đã xảy ra lỗi không mong muốn: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
