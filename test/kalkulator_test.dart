import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/screens/kalkulator.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('calculator switches between manual and CSV sample modes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KalkulatorPage())),
    );

    expect(find.text('Detail Pengiriman'), findsOneWidget);
    await tester.tap(find.text('Sampel CSV 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Sampel Transaksi'), findsOneWidget);
    expect(find.textContaining('TRX_07300'), findsOneWidget);
    expect(find.text('Detail Pengiriman'), findsNothing);

    await tester.tap(find.text('Input Manual'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Pengiriman'), findsOneWidget);
    expect(find.text('Pilih Sampel Transaksi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('category chips stay in sync with the product dropdown', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KalkulatorPage())),
    );

    final modeSelector = tester.getRect(find.byType(SegmentedButton<bool>));
    final firstCategoryChip = tester.getRect(find.byType(ChoiceChip).first);
    expect(
      firstCategoryChip.top - modeSelector.bottom,
      greaterThanOrEqualTo(12),
    );

    await tester.tap(find.text('Kuliner & Makanan Ringan Khas').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Kuliner & Makanan Ringan Khas'), findsNWidgets(2));
  });

  testWidgets('calculator saves a simulation using the shop profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();
    await MerchantData.activateAccount(
      'budi@example.com',
      serverProfile: {
        'nama_toko': 'Kopi Senja',
        'kategori_produk': 'Kopi & Minuman Olahan',
        'provinsi_asal': 'Jawa Barat',
      },
    );

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KalkulatorPage())),
    );
    await tester.tap(
      find.widgetWithText(FilledButton, 'Hitung & Klasifikasikan'),
    );
    await tester.pumpAndSettle();

    expect(MerchantData.simulations.value, hasLength(1));
    expect(
      MerchantData.simulations.value.single.title,
      'Hitung Ongkir & Risiko',
    );
    expect(
      MerchantData.simulations.value.single.category,
      'Kopi & Minuman Olahan',
    );
    expect(MerchantData.simulations.value.single.origin, 'Jawa Barat');
    expect(tester.takeException(), isNull);
  });
}
