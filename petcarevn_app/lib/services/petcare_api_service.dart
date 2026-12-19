import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_models.dart';
import '../models/backend_models.dart';
import 'api_http_helper.dart';

/// Complete REST API client for PetCareVN_BE domain controllers:
/// - PetCatalogController (`/api/pet-species`)
/// - MedicalRecordTypesController (`/api/medical-record-types`)
/// - PetsController (`/api/pets`)
/// - MedicalRecordsController (`/api/pets/{petId}/medical-records` + OCR + Batch)
/// - PetShareProfilesController (`/api/pets/{petId}/share-profile`)
/// - PublicPetProfilesController (`/api/public/pets/{shareToken}`)
class PetCareApiService {
  PetCareApiService({
    http.Client? client,
    String Function()? baseUrlProvider,
  }) : _http = ApiHttpHelper(
         client: client ?? http.Client(),
         baseUrlProvider: baseUrlProvider ?? () => ApiConfig.defaultBaseUrl,
       );

  final ApiHttpHelper _http;
  String get baseUrl => _http.baseUrl;

  // -------------------------------------------------------------------------
  // Catalog (`/api/pet-species`, `/api/medical-record-types`)
  // -------------------------------------------------------------------------

  Future<ApiResponse<List<PetSpeciesDto>>> getActiveSpecies({
    bool includeBreeds = true,
  }) {
    return _http.get<List<PetSpeciesDto>>(
      ApiConfig.petSpecies,
      queryParameters: {'includeBreeds': includeBreeds},
      fromData: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(PetSpeciesDto.fromJson)
          .toList(),
    );
  }

  Future<ApiResponse<List<PetBreedDto>>> getActiveBreedsBySpecies(
    String speciesId, {
    String? keyword,
  }) {
    return _http.get<List<PetBreedDto>>(
      ApiConfig.petSpeciesBreeds(speciesId),
      queryParameters: {
        if (keyword != null && keyword.trim().isNotEmpty)
          'keyword': keyword.trim(),
      },
      fromData: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(PetBreedDto.fromJson)
          .toList(),
    );
  }

  Future<ApiResponse<List<MedicalRecordTypeDto>>> getActiveMedicalRecordTypes() {
    return _http.get<List<MedicalRecordTypeDto>>(
      ApiConfig.medicalRecordTypes,
      fromData: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(MedicalRecordTypeDto.fromJson)
          .toList(),
    );
  }

  // -------------------------------------------------------------------------
  // Pets (`/api/pets`)
  // -------------------------------------------------------------------------

  Future<ApiResponse<List<PetDto>>> getMyPets({
    required String accessToken,
    String? status,
  }) {
    return _http.get<List<PetDto>>(
      ApiConfig.pets,
      accessToken: accessToken,
      queryParameters: {'status': ?status},
      fromData: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(PetDto.fromJson)
          .toList(),
    );
  }

  Future<ApiResponse<PetDto>> getMyPetById({
    required String accessToken,
    required String petId,
  }) {
    return _http.get<PetDto>(
      ApiConfig.petById(petId),
      accessToken: accessToken,
      fromData: (json) => PetDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetDto>> createPet({
    required String accessToken,
    required CreatePetPayload payload,
  }) {
    return _http.post<PetDto>(
      ApiConfig.pets,
      accessToken: accessToken,
      body: payload.toJson(),
      fromData: (json) => PetDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetDto>> updatePet({
    required String accessToken,
    required String petId,
    required CreatePetPayload payload,
  }) {
    return _http.put<PetDto>(
      ApiConfig.petById(petId),
      accessToken: accessToken,
      body: payload.toJson(),
      fromData: (json) => PetDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetDto>> updatePetStatus({
    required String accessToken,
    required String petId,
    required String status,
  }) {
    return _http.patch<PetDto>(
      ApiConfig.petStatus(petId),
      accessToken: accessToken,
      body: {'status': status},
      fromData: (json) => PetDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetAvatarDto>> uploadPetAvatar({
    required String accessToken,
    required String petId,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) {
    return _http.postMultipart<PetAvatarDto>(
      ApiConfig.petAvatar(petId),
      accessToken: accessToken,
      fileFieldName: 'file',
      fileBytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      fromData: (json) => PetAvatarDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<void>> deletePet({
    required String accessToken,
    required String petId,
  }) {
    return _http.delete<void>(
      ApiConfig.petById(petId),
      accessToken: accessToken,
    );
  }

  // -------------------------------------------------------------------------
  // Medical Records + Gemini OCR (`/api/pets/{petId}/medical-records`)
  // -------------------------------------------------------------------------

  Future<ApiResponse<PagedResponseDto<MedicalRecordDto>>> getMedicalTimeline({
    required String accessToken,
    required String petId,
    List<String>? recordTypeIds,
    DateTime? fromDate,
    DateTime? toDate,
    String? keyword,
    int page = 1,
    int pageSize = 50,
  }) {
    return _http.get<PagedResponseDto<MedicalRecordDto>>(
      ApiConfig.medicalRecords(petId),
      accessToken: accessToken,
      queryParameters: {
        if (recordTypeIds != null && recordTypeIds.isNotEmpty)
          'recordTypeId': recordTypeIds,
        if (fromDate != null) 'fromDate': formatDateOnly(fromDate),
        if (toDate != null) 'toDate': formatDateOnly(toDate),
        if (keyword != null && keyword.trim().isNotEmpty)
          'keyword': keyword.trim(),
        'page': page,
        'pageSize': pageSize,
      },
      fromData: (json) => PagedResponseDto.fromJson(
        json as Map<String, dynamic>,
        MedicalRecordDto.fromJson,
      ),
    );
  }

  Future<ApiResponse<MedicalRecordDto>> getMedicalRecordById({
    required String accessToken,
    required String petId,
    required String recordId,
  }) {
    return _http.get<MedicalRecordDto>(
      ApiConfig.medicalRecordById(petId, recordId),
      accessToken: accessToken,
      fromData: (json) =>
          MedicalRecordDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<MedicalRecordDto>> createMedicalRecord({
    required String accessToken,
    required String petId,
    required CreateMedicalRecordPayload payload,
  }) {
    return _http.post<MedicalRecordDto>(
      ApiConfig.medicalRecords(petId),
      accessToken: accessToken,
      body: payload.toJson(),
      fromData: (json) =>
          MedicalRecordDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<OcrExtractDto>> scanMedicalRecordOcr({
    required String accessToken,
    required String petId,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) {
    return _http.postMultipart<OcrExtractDto>(
      ApiConfig.medicalRecordsOcrScan(petId),
      accessToken: accessToken,
      fileFieldName: 'file',
      fileBytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      requestTimeout: const Duration(seconds: 90),
      fromData: (json) => OcrExtractDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<List<MedicalRecordDto>>> batchCreateMedicalRecords({
    required String accessToken,
    required String petId,
    required List<CreateMedicalRecordPayload> items,
    Uint8List? attachmentBytes,
    String? attachmentFileName,
    String mimeType = 'image/jpeg',
  }) {
    return _http.postMultipart<List<MedicalRecordDto>>(
      ApiConfig.medicalRecordsBatch(petId),
      accessToken: accessToken,
      fields: {'itemsJson': jsonEncode(items.map((e) => e.toJson()).toList())},
      fileFieldName: attachmentBytes != null ? 'attachmentFile' : null,
      fileBytes: attachmentBytes,
      fileName: attachmentFileName,
      mimeType: mimeType,
      fromData: (json) => (json as List)
          .whereType<Map<String, dynamic>>()
          .map(MedicalRecordDto.fromJson)
          .toList(),
    );
  }

  Future<ApiResponse<MedicalRecordDto>> updateMedicalRecord({
    required String accessToken,
    required String petId,
    required String recordId,
    required CreateMedicalRecordPayload payload,
  }) {
    return _http.put<MedicalRecordDto>(
      ApiConfig.medicalRecordById(petId, recordId),
      accessToken: accessToken,
      body: payload.toJson(),
      fromData: (json) =>
          MedicalRecordDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<MedicalRecordAttachmentDto>> uploadMedicalAttachment({
    required String accessToken,
    required String petId,
    required String recordId,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) {
    return _http.postMultipart<MedicalRecordAttachmentDto>(
      ApiConfig.medicalRecordAttachment(petId, recordId),
      accessToken: accessToken,
      fileFieldName: 'file',
      fileBytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
      fromData: (json) =>
          MedicalRecordAttachmentDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<MedicalRecordDto>> toggleMedicalRecordComplete({
    required String accessToken,
    required String petId,
    required String recordId,
  }) {
    return _http.patch<MedicalRecordDto>(
      ApiConfig.medicalRecordToggleComplete(petId, recordId),
      accessToken: accessToken,
      fromData: (json) =>
          MedicalRecordDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<void>> deleteMedicalRecord({
    required String accessToken,
    required String petId,
    required String recordId,
  }) {
    return _http.delete<void>(
      ApiConfig.medicalRecordById(petId, recordId),
      accessToken: accessToken,
    );
  }

  // -------------------------------------------------------------------------
  // Share Profile & Public Profile
  // -------------------------------------------------------------------------

  Future<ApiResponse<PetShareProfileDto>> getShareProfile({
    required String accessToken,
    required String petId,
  }) {
    return _http.get<PetShareProfileDto>(
      ApiConfig.petShareProfile(petId),
      accessToken: accessToken,
      fromData: (json) =>
          PetShareProfileDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetShareProfileDto>> upsertShareProfile({
    required String accessToken,
    required String petId,
    required UpdatePetShareProfilePayload payload,
  }) {
    return _http.put<PetShareProfileDto>(
      ApiConfig.petShareProfile(petId),
      accessToken: accessToken,
      body: payload.toJson(),
      fromData: (json) =>
          PetShareProfileDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PetShareProfileDto>> regenerateShareToken({
    required String accessToken,
    required String petId,
  }) {
    return _http.post<PetShareProfileDto>(
      ApiConfig.petShareProfileRegenerate(petId),
      accessToken: accessToken,
      fromData: (json) =>
          PetShareProfileDto.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<PublicPetProfileDto>> getPublicPetProfile(
    String shareToken,
  ) {
    return _http.get<PublicPetProfileDto>(
      ApiConfig.publicPetProfile(shareToken),
      fromData: (json) =>
          PublicPetProfileDto.fromJson(json as Map<String, dynamic>),
    );
  }
}
