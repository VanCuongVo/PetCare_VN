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

  // AuthController (`/api/auth`)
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

  // PetCatalogController (`/api/pet-species`)
  static const String petSpecies = '/api/pet-species';
  static String petSpeciesBreeds(String speciesId) =>
      '/api/pet-species/$speciesId/breeds';

  // MedicalRecordTypesController (`/api/medical-record-types`)
  static const String medicalRecordTypes = '/api/medical-record-types';

  // PetsController (`/api/pets`)
  static const String pets = '/api/pets';
  static String petById(String petId) => '/api/pets/$petId';
  static String petStatus(String petId) => '/api/pets/$petId/status';
  static String petAvatar(String petId) => '/api/pets/$petId/avatar';

  // MedicalRecordsController (`/api/pets/{petId}/medical-records`)
  static String medicalRecords(String petId) =>
      '/api/pets/$petId/medical-records';
  static String medicalRecordById(String petId, String recordId) =>
      '/api/pets/$petId/medical-records/$recordId';
  static String medicalRecordsOcrScan(String petId) =>
      '/api/pets/$petId/medical-records/ocr-scan';
  static String medicalRecordsBatch(String petId) =>
      '/api/pets/$petId/medical-records/batch';
  static String medicalRecordAttachment(String petId, String recordId) =>
      '/api/pets/$petId/medical-records/$recordId/attachment';
  static String medicalRecordToggleComplete(String petId, String recordId) =>
      '/api/pets/$petId/medical-records/$recordId/toggle-complete';

  // PetShareProfilesController (`/api/pets/{petId}/share-profile`)
  static String petShareProfile(String petId) =>
      '/api/pets/$petId/share-profile';
  static String petShareProfileRegenerate(String petId) =>
      '/api/pets/$petId/share-profile/regenerate';

  // PublicPetProfilesController (`/api/public/pets/{shareToken}`)
  static String publicPetProfile(String shareToken) =>
      '/api/public/pets/$shareToken';

  // Module 3: Toxicity Lookup & AI Symptom Triage
  static const String toxicitySync = '/api/toxicity/sync';
  static const String symptomTriageQuota = '/api/symptom-triage/quota';
  static const String aiPackages = '/api/ai-packages';
  static const String aiPackageOrders = '/api/ai-packages/orders';
  static const String aiPackageMyOrders = '/api/ai-packages/orders/me';
  static const String vnPayCreateUrl = '/api/payments/vnpay/create-url';
  static String petSymptomTriage(String petId) =>
      '/api/pets/$petId/symptom-triage';

  static String get deviceInfo {
    if (kIsWeb) return 'PetCareVN Flutter Web';
    return 'PetCareVN Flutter (${defaultTargetPlatform.name})';
  }
}
