import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:petcarevn_app/main.dart';
import 'package:petcarevn_app/state/petcare_store.dart';

void main() {
  Future<void> setMobile390Viewport(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'PetCare VN renders cleanly at 390x844 across all 4 tabs without overflow',
    (WidgetTester tester) async {
      await setMobile390Viewport(tester);
      final store = PetCareStore(referenceDate: DateTime(2026, 12, 5, 12, 30));
      await tester.pumpWidget(PetCareVnApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('PetCare VN'), findsOneWidget);
      expect(find.text('Trang chủ'), findsOneWidget);
      expect(find.text('Hồ sơ'), findsOneWidget);
      expect(find.text('Lịch tiêm'), findsOneWidget);
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(find.text('Quét sổ'), findsOneWidget);

      // Visit Passport tab (all 3 inner sections)
      await tester.tap(find.text('Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('HỘ CHIẾU THÚ CƯNG • PETCARE VN'), findsOneWidget);
      expect(find.text('900215004829104'), findsWidgets);

      await tester.tap(find.text('Sổ tiêm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khám bệnh'));
      await tester.pumpAndSettle();

      // Visit Schedule tab
      await tester.tap(find.text('Lịch tiêm'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch tiêm & nhắc lịch'), findsOneWidget);

      // Visit Settings tab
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
    await tester.pumpWidget(PetCareVnApp(store: store));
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
    final initialCount = store.activePetVaccines.length;

    await tester.pumpWidget(PetCareVnApp(store: store));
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
    await tester.pumpWidget(PetCareVnApp(store: store));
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
