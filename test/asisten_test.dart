import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mitra_kirim/asisten.dart';

void main() {
  testWidgets(
    'assistant shows data header, robot avatar, and prompt shortcuts',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AsistenPage())),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Asisten Mitra Kirim'), findsOneWidget);
      expect(
        find.text('Aktif • Berbasis 5.000 data transaksi UMKM'),
        findsOneWidget,
      );
      expect(find.byType(SvgPicture), findsNWidgets(2));
      expect(find.text('Kurir terbaik ke Papua?'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('assistant-quick-prompts')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
