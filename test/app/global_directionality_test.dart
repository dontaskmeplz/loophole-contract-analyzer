import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loophole_app/app/loophole_app.dart';
import 'package:loophole_app/features/auth/auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Arabic direction applies to a pushed authentication screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(LoopholeApp(initializeSupabase: () async {}));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('ع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final start = find.text('ابدأ الآن');
    expect(Directionality.of(tester.element(start)), TextDirection.rtl);

    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('أنشئ حسابك'))),
      TextDirection.rtl,
    );
  });
}
