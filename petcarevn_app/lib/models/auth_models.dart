/// Generic response envelope matching `PetCareVN_BE.Application.Common.Models.ApiResponse<T>`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.statusCode,
    required this.message,
    this.errorCode,
    this.data,
    this.errors,
    this.timestamp,
  });

  final bool success;
  final int statusCode;
  final String? errorCode;
  final String message;
  final T? data;
  final Map<String, List<String>>? errors;
  final DateTime? timestamp;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, {
    T Function(dynamic json)? fromData,
  }) {
    Map<String, List<String>>? parsedErrors;
    final rawErrors = json['errors'];
    if (rawErrors is Map<String, dynamic>) {
      parsedErrors = rawErrors.map((key, value) {
        if (value is List) {
          return MapEntry(key.toLowerCase(), value.map((e) => '$e').toList());
        }
        return MapEntry(key.toLowerCase(), ['$value']);
      });
    }

    final rawData = json['data'];
    return ApiResponse<T>(
      success: json['success'] == true,
      statusCode: (json['statusCode'] as num?)?.toInt() ?? 200,
      errorCode: json['errorCode'] as String?,
      message: (json['message'] as String?) ?? '',
      data: (rawData != null && fromData != null) ? fromData(rawData) : null,
      errors: parsedErrors,
      timestamp: json['timestamp'] is String
          ? DateTime.tryParse(json['timestamp'] as String)
          : null,
    );
  }
}

/// Structured exception thrown when `PetCareVN_BE` returns an error or network fails.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode = 0,
    this.errorCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int statusCode;
  final String? errorCode;
  final Map<String, List<String>> fieldErrors;

  String? errorForField(String fieldName) {
    final key = fieldName.toLowerCase();
    final list = fieldErrors[key];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  String toString() => 'ApiException($statusCode, $errorCode): $message';
}

/// Matches `PetCareVN_BE.Application.DTOs.Auth.Responses.UserProfileResponse`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isActive,
    required this.createdAt,
    this.phoneNumber,
    this.avatarUrl,
    this.lastLoginAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: '${json['id'] ?? ''}',
      fullName: (json['fullName'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phoneNumber: json['phoneNumber'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      role: (json['role'] as String?) ?? 'User',
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}') ??
          DateTime.now(),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.tryParse('${json['lastLoginAt']}')
          : null,
    );
  }
}

/// Matches `PetCareVN_BE.Application.DTOs.Auth.Responses.AuthResponse`.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.refreshTokenExpiresAt,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final DateTime refreshTokenExpiresAt;
  final UserProfile user;

  bool get isAccessTokenExpired =>
      DateTime.now().toUtc().isAfter(
        accessTokenExpiresAt.toUtc().subtract(const Duration(seconds: 30)),
      );

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? accessTokenExpiresAt,
    DateTime? refreshTokenExpiresAt,
    UserProfile? user,
  }) {
    return AuthSession(
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
      refreshTokenExpiresAt:
          refreshTokenExpiresAt ?? this.refreshTokenExpiresAt,
      user: user ?? this.user,
    );
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: (json['accessToken'] as String?) ?? '',
      refreshToken: (json['refreshToken'] as String?) ?? '',
      accessTokenExpiresAt:
          DateTime.tryParse('${json['accessTokenExpiresAt'] ?? ''}') ??
              DateTime.now().add(const Duration(minutes: 30)),
      refreshTokenExpiresAt:
          DateTime.tryParse('${json['refreshTokenExpiresAt'] ?? ''}') ??
              DateTime.now().add(const Duration(days: 7)),
      user: UserProfile.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Request Payloads matching `PetCareVN_BE.Application.DTOs.Auth.Requests.*`
// ---------------------------------------------------------------------------

class RegisterPayload {
  const RegisterPayload({
    required this.fullName,
    required this.email,
    required this.password,
    required this.confirmPassword,
    this.phoneNumber,
  });

  final String fullName;
  final String email;
  final String? phoneNumber;
  final String password;
  final String confirmPassword;

  Map<String, dynamic> toJson() => {
    'fullName': fullName.trim(),
    'email': email.trim(),
    if (phoneNumber != null && phoneNumber!.trim().isNotEmpty)
      'phoneNumber': phoneNumber!.trim(),
    'password': password,
    'confirmPassword': confirmPassword,
  };
}

class LoginPayload {
  const LoginPayload({
    required this.email,
    required this.password,
    this.deviceInfo,
  });

  final String email;
  final String password;
  final String? deviceInfo;

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'password': password,
    if (deviceInfo != null) 'deviceInfo': deviceInfo,
  };
}

class GoogleLoginPayload {
  const GoogleLoginPayload({required this.idToken, this.deviceInfo});

  final String idToken;
  final String? deviceInfo;

  Map<String, dynamic> toJson() => {
    'idToken': idToken.trim(),
    if (deviceInfo != null) 'deviceInfo': deviceInfo,
  };
}

class RefreshTokenPayload {
  const RefreshTokenPayload({required this.refreshToken, this.deviceInfo});

  final String refreshToken;
  final String? deviceInfo;

  Map<String, dynamic> toJson() => {
    'refreshToken': refreshToken,
    if (deviceInfo != null) 'deviceInfo': deviceInfo,
  };
}

class LogoutPayload {
  const LogoutPayload({this.refreshToken, this.logoutAllDevices = false});

  final String? refreshToken;
  final bool logoutAllDevices;

  Map<String, dynamic> toJson() => {
    if (refreshToken != null) 'refreshToken': refreshToken,
    'logoutAllDevices': logoutAllDevices,
  };
}

class ChangePasswordPayload {
  const ChangePasswordPayload({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmNewPassword,
  });

  final String currentPassword;
  final String newPassword;
  final String confirmNewPassword;

  Map<String, dynamic> toJson() => {
    'currentPassword': currentPassword,
    'newPassword': newPassword,
    'confirmNewPassword': confirmNewPassword,
  };
}

class ForgotPasswordPayload {
  const ForgotPasswordPayload({required this.email});

  final String email;

  Map<String, dynamic> toJson() => {'email': email.trim()};
}

class VerifyOtpPayload {
  const VerifyOtpPayload({required this.email, required this.otp});

  final String email;
  final String otp;

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'otp': otp.trim(),
  };
}

class ResetPasswordPayload {
  const ResetPasswordPayload({
    required this.email,
    required this.otp,
    required this.newPassword,
    required this.confirmNewPassword,
  });

  final String email;
  final String otp;
  final String newPassword;
  final String confirmNewPassword;

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'otp': otp.trim(),
    'newPassword': newPassword,
    'confirmNewPassword': confirmNewPassword,
  };
}
