import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/kalkulator.dart';

void main() {
  testWidgets('category chips stay in sync with the product dropdown', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KalkulatorPage())),
    );

    await tester.tap(find.text('Kuliner').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Kuliner'), findsNWidgets(2));
  });
}
