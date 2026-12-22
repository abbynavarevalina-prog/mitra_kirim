import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/screens/kurir.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('courier selection is saved as a route simulation', (
    tester,
  ) async {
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
      const MaterialApp(
        home: KurirPage(
          initialOrigin: 'Jawa Barat',
          category: 'Kopi & Minuman Olahan',
        ),
      ),
    );
    await tester.ensureVisible(find.text('Pilih J&T Express'));
    await tester.tap(find.text('Pilih J&T Express'));
    await tester.pumpAndSettle();

    final simulation = MerchantData.simulations.value.single;
    expect(simulation.title, 'Cek Kurir Terbaik');
    expect(simulation.origin, 'Jawa Barat');
    expect(simulation.category, 'Kopi & Minuman Olahan');
    expect(simulation.courier, 'J&T Express');
    expect(tester.takeException(), isNull);
  });
}
