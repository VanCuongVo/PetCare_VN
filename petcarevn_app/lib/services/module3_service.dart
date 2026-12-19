import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/auth_models.dart';
import '../models/module3_models.dart';
import 'api_http_helper.dart';

class Module3Service {
  Module3Service({
    required this.baseUrlProvider,
    http.Client? client,
  }) : _http = ApiHttpHelper(
          client: client ?? http.Client(),
          baseUrlProvider: baseUrlProvider,
        );

  static const String _cacheKey = 'petcare_toxicity_items_cache';
  static const String _versionKey = 'petcare_toxicity_data_version';

  final String Function() baseUrlProvider;
  final ApiHttpHelper _http;

  /// Loads offline cache immediately, falling back to bundled seed JSON.
  Future<List<ToxicityItemModel>> loadLocalToxicityItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map((e) => ToxicityItemModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // Fallback to bundled seed below
    }

    final seedRaw = await rootBundle.loadString('assets/data/toxicity_seed.json');
    final list = jsonDecode(seedRaw) as List<dynamic>;
    return list
        .map((e) => ToxicityItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Syncs incrementally from backend if online; silently keeps cache if offline.
  Future<List<ToxicityItemModel>?> syncToxicityFromBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clientVersion = prefs.getInt(_versionKey) ?? 0;

      final res = await _http.get<Map<String, dynamic>>(
        '${ApiConfig.toxicitySync}?clientVersion=$clientVersion',
        fromData: (json) => json as Map<String, dynamic>,
      );

      final data = res.data;
      if (data == null || data['hasUpdate'] != true) return null;

      final itemsRaw = data['items'] as List<dynamic>? ?? const [];
      final items = itemsRaw
          .map((e) => ToxicityItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final serverVersion = (data['serverVersion'] as num?)?.toInt() ?? 1;

      await prefs.setString(
        _cacheKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
      await prefs.setInt(_versionKey, serverVersion);
      return items;
    } catch (_) {
      return null;
    }
  }

  Future<ApiResponse<SymptomTriageQuotaModel>> getQuota({
    required String accessToken,
  }) {
    return _http.get<SymptomTriageQuotaModel>(
      ApiConfig.symptomTriageQuota,
      accessToken: accessToken,
      fromData: (json) =>
          SymptomTriageQuotaModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<SymptomTriageResultModel>>> getHistory({
    required String accessToken,
    required String petId,
  }) {
    return _http.get<List<SymptomTriageResultModel>>(
      ApiConfig.petSymptomTriage(petId),
      accessToken: accessToken,
      fromData: (json) => (json as List<dynamic>? ?? const [])
          .map((e) =>
              SymptomTriageResultModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<SymptomTriageResultModel>> analyzeSymptoms({
    required String accessToken,
    required String petId,
    required String symptoms,
    Uint8List? imageBytes,
    String? imageFileName,
    String imageMimeType = 'image/jpeg',
  }) {
    if (imageBytes != null && imageBytes.isNotEmpty) {
      return _http.postMultipart<SymptomTriageResultModel>(
        ApiConfig.petSymptomTriage(petId),
        accessToken: accessToken,
        fields: {'symptoms': symptoms},
        fileFieldName: 'image',
        fileBytes: imageBytes,
        fileName: imageFileName ?? 'symptom.jpg',
        mimeType: imageMimeType,
        requestTimeout: const Duration(seconds: 90),
        fromData: (json) =>
            SymptomTriageResultModel.fromJson(json as Map<String, dynamic>),
      );
    }

    return _http.postMultipart<SymptomTriageResultModel>(
      ApiConfig.petSymptomTriage(petId),
      accessToken: accessToken,
      fields: {'symptoms': symptoms},
      requestTimeout: const Duration(seconds: 90),
      fromData: (json) =>
          SymptomTriageResultModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<AiPackageModel>>> getAiPackages() {
    return _http.get<List<AiPackageModel>>(
      ApiConfig.aiPackages,
      fromData: (json) => (json as List<dynamic>? ?? const [])
          .map((e) => AiPackageModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<AiPackageOrderModel>> createAiOrder({
    required String accessToken,
    required String packageId,
    String paymentMethod = 'VIETQR',
  }) {
    return _http.post<AiPackageOrderModel>(
      ApiConfig.aiPackageOrders,
      accessToken: accessToken,
      body: {'packageId': packageId, 'paymentMethod': paymentMethod},
      fromData: (json) =>
          AiPackageOrderModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<AiPackageOrderModel>>> getMyAiOrders({
    required String accessToken,
  }) {
    return _http.get<List<AiPackageOrderModel>>(
      ApiConfig.aiPackageMyOrders,
      accessToken: accessToken,
      fromData: (json) => (json as List<dynamic>? ?? const [])
          .map((e) => AiPackageOrderModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createVnPayUrl({
    required String accessToken,
    required String packageId,
  }) {
    return _http.post<Map<String, dynamic>>(
      ApiConfig.vnPayCreateUrl,
      accessToken: accessToken,
      body: {'packageId': packageId},
      fromData: (json) => json as Map<String, dynamic>,
    );
  }
}
