import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vardiyam/main.dart';
import 'package:vardiyam/state/app_controller.dart';

void main() {
  testWidgets('İlk açılış onboarding ve tüm 4 sekme sorunsuz açılır',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppController(enableAlarms: false);
    await controller.load();

    await tester.pumpWidget(VardiyamApp(controller: controller));
    await tester.pumpAndSettle();

    // Onboarding ekranı
    expect(find.text('Hangi vardiyadasın?'), findsOneWidget);
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    // Ana sayfa
    expect(find.text('C Vardiyası'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Takvim sekmesi
    await tester.tap(find.text('Takvim'));
    await tester.pumpAndSettle();
    expect(find.text('C Vardiyası Takvimi'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // İzinler sekmesi
    await tester.tap(find.text('İzinler'));
    await tester.pumpAndSettle();
    expect(find.text('İzin Ekle'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Ayarlar sekmesi
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Nöbet Saati'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
