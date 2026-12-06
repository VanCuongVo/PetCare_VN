import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:petcarevn_app/main.dart';
import 'package:petcarevn_app/services/auth_api_service.dart';
import 'package:petcarevn_app/state/auth_store.dart';
import 'package:petcarevn_app/state/petcare_store.dart';

void main() {
  Future<void> setMobile390Viewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'AuthScreen logs in against PetCareVN_BE /api/auth/login and opens dashboard at 390x844',
    (WidgetTester tester) async {
      await setMobile390Viewport(tester);

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'an@petcare.vn');
        expect(body['password'], '123456');

        return http.Response(
          jsonEncode({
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
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final authStore = AuthStore(
        apiService: AuthApiService(
          client: mockClient,
          baseUrl: 'http://localhost:5050',
        ),
      );
      final petStore = PetCareStore(referenceDate: DateTime(2026, 12, 6, 9, 0));

      await tester.pumpWidget(
        PetCareVnApp(store: petStore, authStore: authStore),
      );
      await tester.pumpAndSettle();

      // Verify AuthScreen renders cleanly at 390x844
      expect(find.text('Chào mừng trở lại'), findsOneWidget);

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
      expect(authStore.currentUser?.fullName, 'Trần Gia An');
      expect(find.textContaining('Trần Gia An'), findsWidgets);
    },
  );

  testWidgets(
    'PetCare VN renders cleanly at 390x844 across all 4 tabs without overflow',
    (WidgetTester tester) async {
      await setMobile390Viewport(tester);
      final store = PetCareStore(referenceDate: DateTime(2026, 12, 5, 12, 30));
      final authStore = AuthStore(initialGuestMode: true);
      await tester.pumpWidget(
        PetCareVnApp(store: store, authStore: authStore),
      );
      await tester.pumpAndSettle();

      expect(find.text('PetCare VN'), findsOneWidget);
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Hồ sơ'), findsOneWidget);
      expect(find.text('Lịch tiêm'), findsOneWidget);
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(find.text('Quét sổ'), findsOneWidget);

      await tester.tap(find.text('Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('HỘ CHIẾU THÚ CƯNG • PETCARE VN'), findsOneWidget);
      expect(find.text('900215004829104'), findsWidgets);

      await tester.tap(find.text('Sổ tiêm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám bệnh'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lịch tiêm'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch tiêm & nhắc lịch'), findsOneWidget);

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Minh Anh'), findsOneWidget);
    },
  );

  testWidgets('Switching pets updates active passport and reminders', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final store = PetCareStore(referenceDate: DateTime(2026, 12, 5, 12, 30));
    final authStore = AuthStore(initialGuestMode: true);
    await tester.pumpWidget(PetCareVnApp(store: store, authStore: authStore));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mochi').first);
    await tester.pumpAndSettle();

    expect(store.activePet.name, 'Mochi');
    expect(find.text('900215004917338'), findsWidgets);

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    expect(find.text('VN-PC-2025-0412'), findsOneWidget);
  });

  testWidgets('OCR scan sheet extracts and saves new vaccine record', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final store = PetCareStore(referenceDate: DateTime(2026, 12, 5, 12, 30));
    final authStore = AuthStore(initialGuestMode: true);
    final initialCount = store.activePetVaccines.length;

    await tester.pumpWidget(PetCareVnApp(store: store, authStore: authStore));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Quét sổ tiêm'));
    await tester.pumpAndSettle();

    expect(find.text('Quét sổ tiêm giấy'), findsOneWidget);

    await tester.tap(find.text('Chụp & nhận diện sổ tiêm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lưu vào sổ tiêm'));
    await tester.pumpAndSettle();

    expect(store.activePetVaccines.length, initialCount + 1);
  });

  testWidgets('Settings tab toggles dark theme mode', (
    WidgetTester tester,
  ) async {
    await setMobile390Viewport(tester);
    final store = PetCareStore(referenceDate: DateTime(2026, 12, 5, 12, 30));
    final authStore = AuthStore(initialGuestMode: true);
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
