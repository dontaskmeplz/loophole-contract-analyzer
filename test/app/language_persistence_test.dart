import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loophole_app/app/loophole_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _showApp(WidgetTester tester) async {
  await tester.pumpWidget(LoopholeApp(initializeSupabase: () async {}));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('Arabic language is restored after app restart', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _showApp(tester);

    await tester.tap(find.text('ع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('loophole_language'), 'arabic');
    expect(find.text('ابدأ الآن'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await _showApp(tester);

    expect(find.text('ابدأ الآن'), findsOneWidget);
    expect(find.text('Get started'), findsNothing);
    expect(
      Directionality.of(tester.element(find.text('ابدأ الآن'))),
      TextDirection.rtl,
    );
  });
}
