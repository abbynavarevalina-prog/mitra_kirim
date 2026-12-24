import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/licenses_page.dart';

void main() {
  testWidgets('license packages are shown in aligned two-column cards', (
    tester,
  ) async {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks([
        'sample-a',
        'sample-b',
        'sample-c',
      ], 'Sample license text');
    });
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: LicensesPage()));
    await tester.pumpAndSettle();

    expect(find.text('Licenses'), findsOneWidget);
    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('license-package-grid')),
    );
    expect(
      (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );
    expect(find.byKey(const ValueKey('license-detail')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
