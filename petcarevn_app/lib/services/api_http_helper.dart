import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/auth_models.dart';

/// Shared HTTP transport helper parsing `PetCareVN_BE` `ApiResponse<T>` envelopes.
class ApiHttpHelper {
  ApiHttpHelper({
    required this.client,
    required this.baseUrlProvider,
    this.timeout = const Duration(seconds: 25),
  });

  final http.Client client;
  final String Function() baseUrlProvider;
  final Duration timeout;

  String get baseUrl => baseUrlProvider();

  Future<ApiResponse<T>> get<T>(
    String path, {
    String? accessToken,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path, queryParameters);
    return _guard(
      () => client.get(uri, headers: _headers(accessToken)).timeout(timeout),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    String? accessToken,
    Object? body,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path);
    return _guard(
      () => client
          .post(
            uri,
            headers: _headers(accessToken),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    String? accessToken,
    Object? body,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path);
    return _guard(
      () => client
          .put(
            uri,
            headers: _headers(accessToken),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    String? accessToken,
    Object? body,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path);
    return _guard(
      () => client
          .patch(
            uri,
            headers: _headers(accessToken),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(timeout),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    String? accessToken,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path);
    return _guard(
      () => client.delete(uri, headers: _headers(accessToken)).timeout(timeout),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> postMultipart<T>(
    String path, {
    String? accessToken,
    Map<String, String> fields = const {},
    String? fileFieldName,
    Uint8List? fileBytes,
    String? fileName,
    String? mimeType,
    Duration? requestTimeout,
    T Function(dynamic json)? fromData,
  }) async {
    final uri = _buildUri(path);
    final request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';
    if (accessToken != null && accessToken.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $accessToken';
    }
    request.fields.addAll(fields);

    if (fileFieldName != null && fileBytes != null && fileName != null) {
      MediaType? contentType;
      if (mimeType != null && mimeType.contains('/')) {
        final parts = mimeType.split('/');
        contentType = MediaType(parts[0], parts[1]);
      }
      request.files.add(
        http.MultipartFile.fromBytes(
          fileFieldName,
          fileBytes,
          filename: fileName,
          contentType: contentType,
        ),
      );
    }

    try {
      final effectiveTimeout = requestTimeout ?? timeout;
      final streamed = await client.send(request).timeout(effectiveTimeout);
      final response = await http.Response.fromStream(streamed);
      return parseResponse<T>(response, fromData: fromData);
    } on TimeoutException {
      throw const ApiException(
        message: 'Hết thời gian kết nối tới máy chủ PetCare VN. Vui lòng thử lại.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message:
            'Không thể kết nối máy chủ ($baseUrl). Hãy kiểm tra backend đang chạy và địa chỉ API.',
      );
    }
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final parsed = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }

    final queryParts = <String>[];
    queryParameters.forEach((key, value) {
      if (value == null) return;
      if (value is Iterable) {
        for (final item in value) {
          queryParts.add(
            '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent('$item')}',
          );
        }
      } else {
        queryParts.add(
          '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent('$value')}',
        );
      }
    });
    if (queryParts.isEmpty) return parsed;
    return parsed.replace(query: queryParts.join('&'));
  }

  Map<String, String> _headers(String? accessToken) => {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
    if (accessToken != null && accessToken.isNotEmpty)
      'Authorization': 'Bearer $accessToken',
  };

  Future<ApiResponse<T>> _guard<T>(
    Future<http.Response> Function() call, {
    T Function(dynamic json)? fromData,
  }) async {
    try {
      final response = await call();
      return parseResponse<T>(response, fromData: fromData);
    } on TimeoutException {
      throw const ApiException(
        message: 'Hết thời gian kết nối tới máy chủ PetCare VN. Vui lòng thử lại.',
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        message:
            'Không thể kết nối máy chủ ($baseUrl). Hãy kiểm tra backend đang chạy và địa chỉ API.',
      );
    }
  }

  ApiResponse<T> parseResponse<T>(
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
      } catch (_) {}
    }

    if (jsonBody != null) {
      final parsed = ApiResponse<T>.fromJson(jsonBody, fromData: fromData);
      final isOk = response.statusCode >= 200 && response.statusCode < 300;
      if (parsed.success && isOk) {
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
