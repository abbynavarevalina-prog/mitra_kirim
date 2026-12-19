import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/beranda.dart';
import 'package:mitra_kirim/merchant_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dashboard greets the signed-in shop and uses its filters', (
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
      MaterialApp(
        home: Scaffold(body: BerandaPage(onOpenCalculator: () {})),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Halo, Kopi Senja'), findsOneWidget);
    expect(find.textContaining('Kopi & Minuman Olahan'), findsWidgets);
    expect(find.text('Jawa Barat'), findsWidgets);
    expect(find.text('Halo, Mitra UMKM'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
