import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:petcarevn_app/models/auth_models.dart';
import 'package:petcarevn_app/services/auth_api_service.dart';
import 'package:petcarevn_app/state/auth_store.dart';

void main() {
  test('AuthApiService maps all 10 PetCareVN_BE auth endpoints accurately', () async {
    final calledEndpoints = <String>[];

    final mockClient = MockClient((request) async {
      calledEndpoints.add('${request.method} ${request.url.path}');

      switch (request.url.path) {
        case '/api/auth/register':
          return _jsonResponse(201, {
            'success': true,
            'statusCode': 201,
            'message': 'Đăng ký thành công.',
            'data': _sampleUserJson(),
          });
        case '/api/auth/login':
        case '/api/auth/google-login':
        case '/api/auth/refresh-token':
          return _jsonResponse(200, {
            'success': true,
            'statusCode': 200,
            'message': 'Thành công.',
            'data': _sampleAuthJson(),
          });
        case '/api/auth/me':
          expect(request.headers['Authorization'], 'Bearer access-token-1');
          return _jsonResponse(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': _sampleUserJson(),
          });
        case '/api/auth/logout':
        case '/api/auth/change-password':
          expect(request.headers['Authorization'], 'Bearer access-token-1');
          return _jsonResponse(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
          });
        case '/api/auth/forgot-password':
        case '/api/auth/verify-otp':
        case '/api/auth/reset-password':
          return _jsonResponse(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
          });
        default:
          return _jsonResponse(404, {
            'success': false,
            'statusCode': 404,
            'message': 'Not found',
          });
      }
    });

    final api = AuthApiService(
      client: mockClient,
      baseUrl: 'http://localhost:5050',
    );

    final reg = await api.register(
      const RegisterPayload(
        fullName: 'Minh Anh',
        email: 'minh@petcare.vn',
        password: 'password123',
        confirmPassword: 'password123',
      ),
    );
    expect(reg.data?.email, 'minh@petcare.vn');

    final login = await api.login(
      const LoginPayload(email: 'minh@petcare.vn', password: 'password123'),
    );
    expect(login.data?.accessToken, 'access-token-1');

    await api.googleLogin(const GoogleLoginPayload(idToken: 'firebase-id-tok'));
    await api.refreshToken(const RefreshTokenPayload(refreshToken: 'ref-1'));
    await api.getProfile(accessToken: 'access-token-1');
    await api.changePassword(
      accessToken: 'access-token-1',
      payload: const ChangePasswordPayload(
        currentPassword: 'old',
        newPassword: 'newpassword',
        confirmNewPassword: 'newpassword',
      ),
    );
    await api.forgotPassword(
      const ForgotPasswordPayload(email: 'minh@petcare.vn'),
    );
    await api.verifyOtp(
      const VerifyOtpPayload(email: 'minh@petcare.vn', otp: '123456'),
    );
    await api.resetPassword(
      const ResetPasswordPayload(
        email: 'minh@petcare.vn',
        otp: '123456',
        newPassword: 'newpassword',
        confirmNewPassword: 'newpassword',
      ),
    );
    await api.logout(
      accessToken: 'access-token-1',
      payload: const LogoutPayload(refreshToken: 'ref-1'),
    );

    expect(calledEndpoints, [
      'POST /api/auth/register',
      'POST /api/auth/login',
      'POST /api/auth/google-login',
      'POST /api/auth/refresh-token',
      'GET /api/auth/me',
      'POST /api/auth/change-password',
      'POST /api/auth/forgot-password',
      'POST /api/auth/verify-otp',
      'POST /api/auth/reset-password',
      'POST /api/auth/logout',
    ]);
  });

  test('AuthStore automatically refreshes token on HTTP 401 and retries /me', () async {
    var meCalls = 0;

    final mockClient = MockClient((request) async {
      if (request.url.path == '/api/auth/me') {
        meCalls++;
        if (meCalls == 1) {
          return _jsonResponse(401, {
            'success': false,
            'statusCode': 401,
            'errorCode': 'UNAUTHORIZED',
            'message': 'Token hết hạn',
          });
        }
        expect(request.headers['Authorization'], 'Bearer refreshed-token-2');
        return _jsonResponse(200, {
          'success': true,
          'statusCode': 200,
          'message': 'OK',
          'data': _sampleUserJson(fullName: 'Minh Anh Updated'),
        });
      }
      if (request.url.path == '/api/auth/refresh-token') {
        return _jsonResponse(200, {
          'success': true,
          'statusCode': 200,
          'message': 'Refreshed',
          'data': _sampleAuthJson(accessToken: 'refreshed-token-2'),
        });
      }
      return _jsonResponse(404, {'success': false, 'statusCode': 404});
    });

    final store = AuthStore(
      apiService: AuthApiService(client: mockClient, baseUrl: 'http://localhost:5050'),
      initialSession: AuthSession.fromJson(_sampleAuthJson()),
    );

    final ok = await store.fetchProfile();
    expect(ok, isTrue);
    expect(meCalls, 2);
    expect(store.session?.accessToken, 'refreshed-token-2');
    expect(store.currentUser?.fullName, 'Minh Anh Updated');
  });
}

http.Response _jsonResponse(int statusCode, Map<String, dynamic> body) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _sampleUserJson({String fullName = 'Minh Anh'}) => {
  'id': '11111111-1111-1111-1111-111111111111',
  'fullName': fullName,
  'email': 'minh@petcare.vn',
  'phoneNumber': '0901234567',
  'role': 'User',
  'isActive': true,
  'createdAt': '2026-12-01T00:00:00Z',
};

Map<String, dynamic> _sampleAuthJson({String accessToken = 'access-token-1'}) => {
  'accessToken': accessToken,
  'refreshToken': 'refresh-token-1',
  'accessTokenExpiresAt':
      DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
  'refreshTokenExpiresAt':
      DateTime.now().add(const Duration(days: 7)).toIso8601String(),
  'user': _sampleUserJson(),
};
