import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:petcarevn_app/models/auth_models.dart';
import 'package:petcarevn_app/models/backend_models.dart';
import 'package:petcarevn_app/services/auth_api_service.dart';
import 'package:petcarevn_app/services/petcare_api_service.dart';
import 'package:petcarevn_app/state/auth_store.dart';
import 'package:petcarevn_app/state/petcare_store.dart';

void main() {
  const speciesId = '10000000-0000-0000-0000-000000000001';
  const breedId = '20000000-0000-0000-0000-000000000001';
  const petId = '30000000-0000-0000-0000-000000000001';
  const recordTypeId = '40000000-0000-0000-0000-000000000001';
  const recordId = '50000000-0000-0000-0000-000000000001';

  test(
    'PetCareApiService covers all PetCatalog, Pets, MedicalRecords, OCR, ShareProfile, and Public endpoints',
    () async {
      final calls = <String>[];

      final mockClient = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');

        switch ('${request.method} ${request.url.path}') {
          case 'GET /api/pet-species':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': [_speciesJson(speciesId, breedId)],
            });
          case 'GET /api/pet-species/$speciesId/breeds':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': [_breedJson(speciesId, breedId)],
            });
          case 'GET /api/medical-record-types':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': [_recordTypeJson(recordTypeId)],
            });
          case 'GET /api/pets':
            expect(request.headers['Authorization'], 'Bearer tok');
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': [_petJson(petId, speciesId, breedId)],
            });
          case 'GET /api/pets/$petId':
          case 'PUT /api/pets/$petId':
          case 'PATCH /api/pets/$petId/status':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': _petJson(petId, speciesId, breedId),
            });
          case 'POST /api/pets':
            return _json(201, {
              'success': true,
              'statusCode': 201,
              'message': 'Created',
              'data': _petJson(petId, speciesId, breedId),
            });
          case 'POST /api/pets/$petId/avatar':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {'avatarUrl': '/uploads/pets/avatar.jpg'},
            });
          case 'DELETE /api/pets/$petId':
            return _json(200, {'success': true, 'statusCode': 200, 'message': 'OK'});
          case 'GET /api/pets/$petId/medical-records':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {
                'items': [_recordJson(recordId, petId, recordTypeId)],
                'page': 1,
                'pageSize': 50,
                'totalCount': 1,
                'totalPages': 1,
                'hasPreviousPage': false,
                'hasNextPage': false,
              },
            });
          case 'GET /api/pets/$petId/medical-records/$recordId':
          case 'PUT /api/pets/$petId/medical-records/$recordId':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': _recordJson(recordId, petId, recordTypeId),
            });
          case 'POST /api/pets/$petId/medical-records':
            return _json(201, {
              'success': true,
              'statusCode': 201,
              'message': 'Created',
              'data': _recordJson(recordId, petId, recordTypeId),
            });
          case 'POST /api/pets/$petId/medical-records/ocr-scan':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {
                'warnings': <String>[],
                'items': [
                  {
                    'recordTypeId': recordTypeId,
                    'recordTypeCode': 'VACCINE',
                    'recordTypeName': 'Tiêm phòng',
                    'title': 'Nobivac 7 bệnh',
                    'eventDate': '2026-12-01',
                    'nextDueDate': '2027-12-01',
                    'confidence': 0.94,
                    'lowConfidenceFields': <String>[],
                  },
                ],
              },
            });
          case 'POST /api/pets/$petId/medical-records/batch':
            return _json(201, {
              'success': true,
              'statusCode': 201,
              'message': 'Created',
              'data': [_recordJson(recordId, petId, recordTypeId)],
            });
          case 'POST /api/pets/$petId/medical-records/$recordId/attachment':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {'attachmentUrl': '/uploads/records/doc.jpg'},
            });
          case 'DELETE /api/pets/$petId/medical-records/$recordId':
            return _json(200, {'success': true, 'statusCode': 200, 'message': 'OK'});
          case 'GET /api/pets/$petId/share-profile':
          case 'PUT /api/pets/$petId/share-profile':
          case 'POST /api/pets/$petId/share-profile/regenerate':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {
                'petId': petId,
                'shareToken': 'abc123token',
                'shareUrl': 'http://localhost:5050/p/abc123token',
                'status': 'Active',
                'showOwnerName': true,
                'showOwnerPhone': false,
                'showCheckupHistory': true,
                'viewCount': 3,
              },
            });
          case 'GET /api/public/pets/abc123token':
            return _json(200, {
              'success': true,
              'statusCode': 200,
              'message': 'OK',
              'data': {
                'pet': {
                  'name': 'Milo',
                  'speciesCode': 'DOG',
                  'speciesName': 'Chó',
                  'breedName': 'Corgi',
                  'gender': 'Male',
                  'weightKg': 11.4,
                  'isNeutered': true,
                  'status': 'Active',
                },
                'vaccinations': [
                  {
                    'recordTypeCode': 'VACCINE',
                    'recordTypeName': 'Tiêm phòng',
                    'title': 'Vắc-xin 7 bệnh',
                    'eventDate': '2026-12-01',
                    'nextDueDate': '2027-12-01',
                  },
                ],
                'dewormings': <dynamic>[],
                'checkups': <dynamic>[],
              },
            });
          default:
            return _json(404, {
              'success': false,
              'statusCode': 404,
              'message': 'Unexpected route ${request.method} ${request.url.path}',
            });
        }
      });

      final api = PetCareApiService(
        client: mockClient,
        baseUrlProvider: () => 'http://localhost:5050',
      );

      final species = await api.getActiveSpecies(includeBreeds: true);
      expect(species.data?.length, 1);
      await api.getActiveBreedsBySpecies(speciesId);
      await api.getActiveMedicalRecordTypes();

      final pets = await api.getMyPets(accessToken: 'tok');
      expect(pets.data?.first.name, 'Milo');
      await api.getMyPetById(accessToken: 'tok', petId: petId);
      await api.createPet(
        accessToken: 'tok',
        payload: const CreatePetPayload(name: 'Milo', breedId: breedId),
      );
      await api.updatePet(
        accessToken: 'tok',
        petId: petId,
        payload: const CreatePetPayload(name: 'Milo', breedId: breedId),
      );
      await api.updatePetStatus(
        accessToken: 'tok',
        petId: petId,
        status: 'Active',
      );
      await api.uploadPetAvatar(
        accessToken: 'tok',
        petId: petId,
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'avatar.jpg',
      );
      await api.deletePet(accessToken: 'tok', petId: petId);

      final timeline = await api.getMedicalTimeline(
        accessToken: 'tok',
        petId: petId,
      );
      expect(timeline.data?.items.length, 1);
      await api.getMedicalRecordById(
        accessToken: 'tok',
        petId: petId,
        recordId: recordId,
      );
      final recordPayload = CreateMedicalRecordPayload(
        recordTypeId: recordTypeId,
        title: 'Vắc-xin 7 bệnh',
        eventDate: DateTime(2026, 12, 1),
        nextDueDate: DateTime(2027, 12, 1),
      );
      await api.createMedicalRecord(
        accessToken: 'tok',
        petId: petId,
        payload: recordPayload,
      );
      final ocr = await api.scanMedicalRecordOcr(
        accessToken: 'tok',
        petId: petId,
        bytes: Uint8List.fromList([9, 8, 7]),
        fileName: 'booklet.jpg',
      );
      expect(ocr.data?.items.first.title, 'Nobivac 7 bệnh');
      await api.batchCreateMedicalRecords(
        accessToken: 'tok',
        petId: petId,
        items: [recordPayload],
      );
      await api.updateMedicalRecord(
        accessToken: 'tok',
        petId: petId,
        recordId: recordId,
        payload: recordPayload,
      );
      await api.uploadMedicalAttachment(
        accessToken: 'tok',
        petId: petId,
        recordId: recordId,
        bytes: Uint8List.fromList([4, 5, 6]),
        fileName: 'receipt.jpg',
      );
      await api.deleteMedicalRecord(
        accessToken: 'tok',
        petId: petId,
        recordId: recordId,
      );

      final share = await api.getShareProfile(accessToken: 'tok', petId: petId);
      expect(share.data?.shareToken, 'abc123token');
      await api.upsertShareProfile(
        accessToken: 'tok',
        petId: petId,
        payload: const UpdatePetShareProfilePayload(status: 'Active'),
      );
      await api.regenerateShareToken(accessToken: 'tok', petId: petId);

      final pub = await api.getPublicPetProfile('abc123token');
      expect(pub.data?.petName, 'Milo');
      expect(pub.data?.vaccinations.length, 1);

      expect(calls.length, 22);
    },
  );

  test('PetCareStore syncs catalog, pets, and medical records when authenticated', () async {
    final mockClient = MockClient((request) async {
      switch ('${request.method} ${request.url.path}') {
        case 'GET /api/pet-species':
          return _json(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [_speciesJson(speciesId, breedId)],
          });
        case 'GET /api/medical-record-types':
          return _json(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [_recordTypeJson(recordTypeId)],
          });
        case 'GET /api/pets':
          return _json(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [_petJson(petId, speciesId, breedId)],
          });
        case 'GET /api/pets/$petId':
          return _json(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': _petJson(petId, speciesId, breedId),
          });
        case 'GET /api/pets/$petId/medical-records':
          return _json(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': {
              'items': [_recordJson(recordId, petId, recordTypeId)],
              'page': 1,
              'pageSize': 50,
              'totalCount': 1,
              'totalPages': 1,
              'hasPreviousPage': false,
              'hasNextPage': false,
            },
          });
        default:
          return _json(404, {'success': false, 'statusCode': 404});
      }
    });

    final authStore = AuthStore(
      apiService: AuthApiService(client: mockClient, baseUrl: 'http://localhost:5050'),
      initialSession: AuthSession(
        accessToken: 'tok',
        refreshToken: 'ref',
        accessTokenExpiresAt: DateTime.now().add(const Duration(hours: 1)),
        refreshTokenExpiresAt: DateTime.now().add(const Duration(days: 7)),
        user: UserProfile(
          id: 'u1',
          fullName: 'Võ Văn Cường',
          email: 'cuong@petcare.vn',
          role: 'User',
          isActive: true,
          createdAt: DateTime(2026, 12, 1),
        ),
      ),
    );

    final store = PetCareStore(
      referenceDate: DateTime(2026, 12, 9),
      authStore: authStore,
      apiService: PetCareApiService(
        client: mockClient,
        baseUrlProvider: () => authStore.baseUrl,
      ),
    );

    await store.syncWithBackend();

    expect(store.catalogSpecies.length, 1);
    expect(store.recordTypes.length, 1);
    expect(store.pets.length, 1);
    expect(store.activePet.name, 'Milo');
    expect(store.activePetVaccines.length, 1);
    expect(store.activePetReminders.length, 1);
  });
}

http.Response _json(int statusCode, Map<String, dynamic> body) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _breedJson(String speciesId, String breedId) => {
  'id': breedId,
  'speciesId': speciesId,
  'speciesCode': 'DOG',
  'speciesName': 'Chó',
  'name': 'Corgi',
  'displayOrder': 1,
  'status': 'Active',
};

Map<String, dynamic> _speciesJson(String speciesId, String breedId) => {
  'id': speciesId,
  'code': 'DOG',
  'name': 'Chó',
  'displayOrder': 1,
  'status': 'Active',
  'breeds': [_breedJson(speciesId, breedId)],
};

Map<String, dynamic> _recordTypeJson(String id) => {
  'id': id,
  'code': 'VACCINE',
  'name': 'Tiêm phòng',
  'displayOrder': 1,
  'status': 'Active',
};

Map<String, dynamic> _petJson(String id, String speciesId, String breedId) => {
  'id': id,
  'name': 'Milo',
  'speciesId': speciesId,
  'speciesCode': 'DOG',
  'speciesName': 'Chó',
  'breedId': breedId,
  'breedName': 'Corgi',
  'gender': 'Male',
  'dateOfBirth': '2024-09-14',
  'isBirthDateEstimated': false,
  'weightKg': 11.4,
  'isNeutered': true,
  'allergies': 'Không',
  'status': 'Active',
  'createdAt': '2026-12-01T00:00:00Z',
};

Map<String, dynamic> _recordJson(String id, String petId, String typeId) => {
  'id': id,
  'petId': petId,
  'recordTypeId': typeId,
  'recordTypeCode': 'VACCINE',
  'recordTypeName': 'Tiêm phòng',
  'title': 'Vắc-xin 7 bệnh',
  'eventDate': '2026-12-01',
  'nextDueDate': '2027-12-01',
  'clinicName': 'PetPro Q.3',
  'veterinarianName': 'BS. Thảo',
  'notes': 'Mũi định kỳ',
  'status': 'Active',
  'createdAt': '2026-12-01T00:00:00Z',
};
