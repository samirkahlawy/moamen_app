import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the location permission page before the app', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(home: LocationGate(child: Text('app ready'))),
    );
    await tester.pumpAndSettle();

    expect(find.text('تحديد الموقع'), findsOneWidget);
    expect(find.text('السماح بالوصول للموقع'), findsOneWidget);
    expect(find.text('تخطي الآن'), findsOneWidget);
  });

  testWidgets('skip stores the decision and opens the app', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(home: LocationGate(child: Text('app ready'))),
    );
    await tester.pumpAndSettle();

    final skipButton = find.text('تخطي الآن');
    await tester.ensureVisible(skipButton);
    await tester.tap(skipButton);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();

    expect(find.text('app ready'), findsOneWidget);
    expect(prefs.getBool(userLocationFlowDoneKey), isTrue);
    expect(prefs.getBool(userLocationSkippedKey), isTrue);
  });
}
