import 'package:flutter/foundation.dart';

/// Backend API configuration & endpoints for PetCareVN_BE.
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Default base URL resolved from `--dart-define=API_BASE_URL` or platform.
  /// - Android emulator reaches host localhost via `10.0.2.2`.
  /// - Web / iOS simulator / Windows / macOS reach `localhost:5050`.
  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalize(_envBaseUrl);
    }
    if (kIsWeb) {
      return 'http://localhost:5050';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5050';
    }
    return 'http://localhost:5050';
  }

  static String _normalize(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static String normalizeBaseUrl(String url) => _normalize(url);

  // AuthController routes (`/api/auth`)
  static const String register = '/api/auth/register';
  static const String login = '/api/auth/login';
  static const String googleLogin = '/api/auth/google-login';
  static const String refreshToken = '/api/auth/refresh-token';
  static const String logout = '/api/auth/logout';
  static const String changePassword = '/api/auth/change-password';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String verifyOtp = '/api/auth/verify-otp';
  static const String resetPassword = '/api/auth/reset-password';
  static const String profile = '/api/auth/me';

  static String get deviceInfo {
    if (kIsWeb) return 'PetCareVN Flutter Web';
    return 'PetCareVN Flutter (${defaultTargetPlatform.name})';
  }
}
