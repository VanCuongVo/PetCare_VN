import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_models.dart';

/// HTTP client covering all 10 authentication endpoints in `PetCareVN_BE`.
class AuthApiService {
  AuthApiService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       _baseUrl = ApiConfig.normalizeBaseUrl(baseUrl ?? ApiConfig.defaultBaseUrl);

  final http.Client _client;
  final Duration timeout;
  String _baseUrl;

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = ApiConfig.normalizeBaseUrl(newBaseUrl);
  }

  /// `POST /api/auth/register`
  Future<ApiResponse<UserProfile>> register(RegisterPayload payload) {
    return _post<UserProfile>(
      ApiConfig.register,
      body: payload.toJson(),
      fromData: (json) => UserProfile.fromJson(json as Map<String, dynamic>),
    );
  }

  /// `POST /api/auth/login`
  Future<ApiResponse<AuthSession>> login(LoginPayload payload) {
    return _post<AuthSession>(
      ApiConfig.login,
      body: payload.toJson(),
      fromData: (json) => AuthSession.fromJson(json as Map<String, dynamic>),
    );
  }

  /// `POST /api/auth/google-login`
  Future<ApiResponse<AuthSession>> googleLogin(GoogleLoginPayload payload) {
    return _post<AuthSession>(
      ApiConfig.googleLogin,
      body: payload.toJson(),
      fromData: (json) => AuthSession.fromJson(json as Map<String, dynamic>),
    );
  }

  /// `POST /api/auth/refresh-token`
  Future<ApiResponse<AuthSession>> refreshToken(RefreshTokenPayload payload) {
    return _post<AuthSession>(
      ApiConfig.refreshToken,
      body: payload.toJson(),
      fromData: (json) => AuthSession.fromJson(json as Map<String, dynamic>),
    );
  }

  /// `POST /api/auth/logout` (requires Bearer JWT)
  Future<ApiResponse<void>> logout({
    required String accessToken,
    LogoutPayload? payload,
  }) {
    return _post<void>(
      ApiConfig.logout,
      accessToken: accessToken,
      body: (payload ?? const LogoutPayload()).toJson(),
    );
  }

  /// `POST /api/auth/change-password` (requires Bearer JWT)
  Future<ApiResponse<void>> changePassword({
    required String accessToken,
    required ChangePasswordPayload payload,
  }) {
    return _post<void>(
      ApiConfig.changePassword,
      accessToken: accessToken,
      body: payload.toJson(),
    );
  }

  /// `POST /api/auth/forgot-password`
  Future<ApiResponse<void>> forgotPassword(ForgotPasswordPayload payload) {
    return _post<void>(
      ApiConfig.forgotPassword,
      body: payload.toJson(),
    );
  }

  /// `POST /api/auth/verify-otp`
  Future<ApiResponse<void>> verifyOtp(VerifyOtpPayload payload) {
    return _post<void>(
      ApiConfig.verifyOtp,
      body: payload.toJson(),
    );
  }

  /// `POST /api/auth/reset-password`
  Future<ApiResponse<void>> resetPassword(ResetPasswordPayload payload) {
    return _post<void>(
      ApiConfig.resetPassword,
      body: payload.toJson(),
    );
  }

  /// `GET /api/auth/me` (requires Bearer JWT)
  Future<ApiResponse<UserProfile>> getProfile({required String accessToken}) {
    return _get<UserProfile>(
      ApiConfig.profile,
      accessToken: accessToken,
      fromData: (json) => UserProfile.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<T>> _get<T>(
    String path, {
    String? accessToken,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = _headers(accessToken);

    try {
      final response = await _client.get(uri, headers: headers).timeout(timeout);
      return _parseResponse<T>(response, fromData: fromData);
    } on TimeoutException {
      throw const ApiException(
        message: 'Hết thời gian kết nối tới máy chủ PetCare VN. Vui lòng thử lại.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message:
            'Không thể kết nối máy chủ ($_baseUrl). Hãy kiểm tra backend đang chạy và địa chỉ API.',
      );
    }
  }

  Future<ApiResponse<T>> _post<T>(
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = _headers(accessToken);

    try {
      final response = await _client
          .post(
            uri,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout);
      return _parseResponse<T>(response, fromData: fromData);
    } on TimeoutException {
      throw const ApiException(
        message: 'Hết thời gian kết nối tới máy chủ PetCare VN. Vui lòng thử lại.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message:
            'Không thể kết nối máy chủ ($_baseUrl). Hãy kiểm tra backend đang chạy và địa chỉ API.',
      );
    }
  }

  Map<String, String> _headers(String? accessToken) {
    return {
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (accessToken != null && accessToken.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
    };
  }

  ApiResponse<T> _parseResponse<T>(
    http.Response response, {
    T Function(dynamic json)? fromData,
  }) {
    Map<String, dynamic>? jsonBody;
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          jsonBody = decoded;
        }
      } catch (_) {
        // Non-JSON error body handled below.
      }
    }

    if (jsonBody != null) {
      final parsed = ApiResponse<T>.fromJson(jsonBody, fromData: fromData);
      final isOkStatus =
          response.statusCode >= 200 && response.statusCode < 300;
      if (parsed.success && isOkStatus) {
        return parsed;
      }

      throw ApiException(
        message: parsed.message.isNotEmpty
            ? parsed.message
            : 'Yêu cầu thất bại (${response.statusCode}).',
        statusCode:
            parsed.statusCode != 0 ? parsed.statusCode : response.statusCode,
        errorCode: parsed.errorCode,
        fieldErrors: parsed.errors ?? const {},
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ApiResponse<T>(
        success: true,
        statusCode: response.statusCode,
        message: 'Thành công',
      );
    }

    throw ApiException(
      message: 'Máy chủ phản hồi lỗi (HTTP ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }
}
