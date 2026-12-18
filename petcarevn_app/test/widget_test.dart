import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:petcarevn_app/main.dart';
import 'package:petcarevn_app/models/auth_models.dart';
import 'package:petcarevn_app/services/auth_api_service.dart';
import 'package:petcarevn_app/services/petcare_api_service.dart';
import 'package:petcarevn_app/state/auth_store.dart';
import 'package:petcarevn_app/state/petcare_store.dart';
import 'package:petcarevn_app/widgets/pet_illustrations.dart';

void main() {
  const speciesDogId = '10000000-0000-0000-0000-000000000001';
  const speciesCatId = '10000000-0000-0000-0000-000000000002';
  const breedCorgiId = '20000000-0000-0000-0000-000000000001';
  const breedBshId = '20000000-0000-0000-0000-000000000002';
  const petOneId = '30000000-0000-0000-0000-000000000001';
  const petTwoId = '30000000-0000-0000-0000-000000000002';
  const vaccineTypeId = '40000000-0000-0000-0000-000000000001';

  Future<void> setMobile390Viewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  AuthSession buildAuthenticatedSession() {
    return AuthSession(
      accessToken: 'jwt-access-123',
      refreshToken: 'jwt-refresh-456',
      accessTokenExpiresAt: DateTime.now().add(const Duration(hours: 1)),
      refreshTokenExpiresAt: DateTime.now().add(const Duration(days: 7)),
      user: UserProfile(
        id: '11111111-1111-1111-1111-111111111111',
        fullName: 'Trần Gia An',
        email: 'an@petcare.vn',
        phoneNumber: '0909123456',
        role: 'User',
        isActive: true,
        createdAt: DateTime(2026, 12, 1),
      ),
    );
  }

  http.Response jsonRes(int statusCode, Map<String, dynamic> body) {
    return http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  MockClient buildBackendMockClient({
    required List<Map<String, dynamic>> recordsForPetOne,
  }) {
    final petOne = {
      'id': petOneId,
      'name': 'Bông',
      'speciesId': speciesDogId,
      'speciesCode': 'DOG',
      'speciesName': 'Chó',
      'breedId': breedCorgiId,
      'breedName': 'Corgi',
      'gender': 'Male',
      'dateOfBirth': '2024-09-14',
      'isBirthDateEstimated': false,
      'weightKg': 11.4,
      'isNeutered': true,
      'allergies': 'Không',
      'medicalConditions': 'Ổn định',
      'status': 'Active',
      'createdAt': '2026-12-01T00:00:00Z',
    };
    final petTwo = {
      'id': petTwoId,
      'name': 'Cam',
      'speciesId': speciesCatId,
      'speciesCode': 'CAT',
      'speciesName': 'Mèo',
      'breedId': breedBshId,
      'breedName': 'Mèo Anh lông ngắn',
      'gender': 'Female',
      'dateOfBirth': '2025-05-20',
      'isBirthDateEstimated': false,
      'weightKg': 4.2,
      'isNeutered': true,
      'status': 'Active',
      'createdAt': '2026-12-01T00:00:00Z',
    };

    return MockClient((request) async {
      switch ('${request.method} ${request.url.path}') {
        case 'GET /api/pet-species':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [
              {
                'id': speciesDogId,
                'code': 'DOG',
                'name': 'Chó',
                'breeds': [
                  {'id': breedCorgiId, 'speciesId': speciesDogId, 'name': 'Corgi'},
                ],
              },
              {
                'id': speciesCatId,
                'code': 'CAT',
                'name': 'Mèo',
                'breeds': [
                  {
                    'id': breedBshId,
                    'speciesId': speciesCatId,
                    'name': 'Mèo Anh lông ngắn',
                  },
                ],
              },
            ],
          });
        case 'GET /api/medical-record-types':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [
              {
                'id': vaccineTypeId,
                'code': 'VACCINE',
                'name': 'Tiêm phòng',
                'status': 'Active',
              },
            ],
          });
        case 'GET /api/pets':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': [petOne, petTwo],
          });
        case 'GET /api/pets/$petOneId':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': petOne,
          });
        case 'GET /api/pets/$petTwoId':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': petTwo,
          });
        case 'GET /api/pets/$petOneId/medical-records':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': {
              'items': recordsForPetOne,
              'page': 1,
              'pageSize': 50,
              'totalCount': recordsForPetOne.length,
              'totalPages': 1,
              'hasPreviousPage': false,
              'hasNextPage': false,
            },
          });
        case 'GET /api/pets/$petTwoId/medical-records':
          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'OK',
            'data': {
              'items': <dynamic>[],
              'page': 1,
              'pageSize': 50,
              'totalCount': 0,
              'totalPages': 1,
              'hasPreviousPage': false,
              'hasNextPage': false,
            },
          });
        case 'POST /api/pets/$petOneId/medical-records/batch':
          final newRec = {
            'id': '50000000-0000-0000-0000-000000000099',
            'petId': petOneId,
            'recordTypeId': vaccineTypeId,
            'recordTypeCode': 'VACCINE',
            'recordTypeName': 'Tiêm phòng',
            'title': 'Rabisin phòng dại',
            'eventDate': '2026-12-05',
            'nextDueDate': '2027-12-05',
            'status': 'Active',
            'createdAt': '2026-12-05T00:00:00Z',
          };
          recordsForPetOne.add(newRec);
          return jsonRes(201, {
            'success': true,
            'statusCode': 201,
            'message': 'Created',
            'data': [newRec],
          });
        default:
          return jsonRes(404, {'success': false, 'statusCode': 404});
      }
    });
  }

  testWidgets(
    'AuthScreen logs in against PetCareVN_BE /api/auth/login and opens empty dashboard with zero mock data',
    (WidgetTester tester) async {
      await setMobile390Viewport(tester);

      final mockClient = MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/auth/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['email'], 'an@petcare.vn');
          expect(body['password'], '123456');

          return jsonRes(200, {
            'success': true,
            'statusCode': 200,
            'message': 'Đăng nhập thành công.',
            'data': {
              'accessToken': 'jwt-access-123',
              'refreshToken': 'jwt-refresh-456',
              'accessTokenExpiresAt':
                  DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
              'refreshTokenExpiresAt':
                  DateTime.now().add(const Duration(days: 7)).toIso8601String(),
              'user': {
                'id': '11111111-1111-1111-1111-111111111111',
                'fullName': 'Trần Gia An',
                'email': 'an@petcare.vn',
                'phoneNumber': '0909123456',
                'role': 'User',
                'isActive': true,
                'createdAt': '2026-12-01T00:00:00Z',
              },
            },
          });
        }
        return jsonRes(200, {
          'success': true,
          'statusCode': 200,
          'message': 'OK',
          'data': <dynamic>[],
        });
      });

      final authStore = AuthStore(
        apiService: AuthApiService(
          client: mockClient,
          baseUrl: 'http://localhost:5050',
        ),
      );
      final petStore = PetCareStore(
        referenceDate: DateTime(2026, 12, 6, 9, 0),
        authStore: authStore,
        apiService: PetCareApiService(
          client: mockClient,
          baseUrlProvider: () => authStore.baseUrl,
        ),
      );

      await tester.pumpWidget(
        PetCareVnApp(store: petStore, authStore: authStore),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chào mừng trở lại'), findsOneWidget);
      expect(find.text('Dùng thử nhanh không cần đăng nhập'), findsNothing);
      expect(
        find.image(const AssetImage(PetCareAssets.logo)),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'an@petcare.vn',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        '123456',
      );
      await tester.tap(find.text('Đăng nhập').last);
      await tester.pumpAndSettle();

      expect(authStore.isAuthenticated, isTrue);
      expect(petStore.isBackendMode, isTrue);
      expect(authStore.currentUser?.fullName, 'Trần Gia An');
      expect(find.textContaining('Trần Gia An'), findsWidgets);
      expect(find.text('Chưa có bé cưng nào'), findsOneWidget);
      expect(
        find.image(const AssetImage(PetCareAssets.homeCare)),
        findsOneWidget,
      );
    },
  );

  test('PetCareVnApp default factory starts empty with zero seeded mock pets', () {
    final app = PetCareVnApp();
    expect(app.store.isBackendMode, isFalse);
    expect(app.store.pets, isEmpty);
    expect(app.store.activePetReminders, isEmpty);
    expect(app.store.activePetVaccines, isEmpty);
  });

  testWidgets(
    'PetCare VN renders authenticated backend pets cleanly at 390x844 across all 4 tabs',
    (WidgetTester tester) async {
      await setMobile390Viewport(tester);
      final records = <Map<String, dynamic>>[];
      final mockClient = buildBackendMockClient(recordsForPetOne: records);

      final authStore = AuthStore(
        apiService: AuthApiService(client: mockClient),
        initialSession: buildAuthenticatedSession(),
      );
      final store = PetCareStore(
        referenceDate: DateTime(2026, 12, 5, 12, 30),
        authStore: authStore,
        apiService: PetCareApiService(
          client: mockClient,
          baseUrlProvider: () => authStore.baseUrl,
        ),
      );

      await tester.pumpWidget(
        PetCareVnApp(store: store, authStore: authStore),
      );
      await tester.pumpAndSettle();

      expect(find.text('PetCare VN'), findsOneWidget);
      expect(find.text('Bông'), findsWidgets);

      await tester.tap(find.text('Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('HỘ CHIẾU THÚ CƯNG • PETCARE VN'), findsOneWidget);
      expect(find.text('30000000'), findsWidgets);

      await tester.tap(find.text('Sổ tiêm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám bệnh'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lịch tiêm'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch tiêm & nhắc lịch'), findsOneWidget);
      expect(
        find.image(const AssetImage(PetCareAssets.groomingCare)),
        findsWidgets,
      );

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Trần Gia An'), findsOneWidget);
    },
  );

  testWidgets('Switching pets updates active passport from backend data', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final mockClient = buildBackendMockClient(recordsForPetOne: []);
    final authStore = AuthStore(
      apiService: AuthApiService(client: mockClient),
      initialSession: buildAuthenticatedSession(),
    );
    final store = PetCareStore(
      referenceDate: DateTime(2026, 12, 5, 12, 30),
      authStore: authStore,
      apiService: PetCareApiService(
        client: mockClient,
        baseUrlProvider: () => authStore.baseUrl,
      ),
    );

    await tester.pumpWidget(PetCareVnApp(store: store, authStore: authStore));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cam').first);
    await tester.pumpAndSettle();

    expect(store.activePet.name, 'Cam');

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    expect(find.text('Mèo • Mèo Anh lông ngắn'), findsOneWidget);
  });

  testWidgets('OCR scan sheet saves medical record batch to PetCareVN_BE', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final records = <Map<String, dynamic>>[];
    final mockClient = buildBackendMockClient(recordsForPetOne: records);
    final authStore = AuthStore(
      apiService: AuthApiService(client: mockClient),
      initialSession: buildAuthenticatedSession(),
    );
    final store = PetCareStore(
      referenceDate: DateTime(2026, 12, 5, 12, 30),
      authStore: authStore,
      apiService: PetCareApiService(
        client: mockClient,
        baseUrlProvider: () => authStore.baseUrl,
      ),
    );

    await tester.pumpWidget(PetCareVnApp(store: store, authStore: authStore));
    await tester.pumpAndSettle();
    expect(store.activePetVaccines.length, 0);

    await tester.tap(find.bySemanticsLabel('Quét sổ tiêm'));
    await tester.pumpAndSettle();
    expect(find.text('Quét sổ tiêm giấy'), findsOneWidget);
    expect(
      find.image(const AssetImage(PetCareAssets.vetClinic)),
      findsWidgets,
    );

    await tester.tap(find.text('Nhập thông tin sổ tiêm thủ công'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('ocr_title_field')),
      'Rabisin phòng dại',
    );
    await tester.tap(find.text('Lưu vào sổ tiêm'));
    await tester.pumpAndSettle();

    expect(store.activePetVaccines.length, 1);
    expect(store.activePetVaccines.first.vaccineName, 'Rabisin phòng dại');
  });

  testWidgets('Settings tab toggles dark theme mode', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final mockClient = buildBackendMockClient(recordsForPetOne: []);
    final authStore = AuthStore(
      apiService: AuthApiService(client: mockClient),
      initialSession: buildAuthenticatedSession(),
    );
    final store = PetCareStore(
      referenceDate: DateTime(2026, 12, 5, 12, 30),
      authStore: authStore,
      apiService: PetCareApiService(
        client: mockClient,
        baseUrlProvider: () => authStore.baseUrl,
      ),
    );

    await tester.pumpWidget(PetCareVnApp(store: store, authStore: authStore));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cài đặt'));
    await tester.pumpAndSettle();

    final settingsScrollable = find.descendant(
      of: find.byKey(const Key('settings_list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Tối'),
      250,
      scrollable: settingsScrollable,
    );
    await tester.ensureVisible(find.text('Tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();

    expect(store.themeMode, ThemeMode.dark);
  });
}
