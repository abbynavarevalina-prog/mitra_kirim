import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/routes/stats':
          return http.Response(
            jsonEncode({
              'ditemukan': true,
              'kurir_terbaik': 'J&T Express',
              'estimasi_ongkir': 15000,
            }),
            200,
          );
        case '/api/transactions':
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'layanan_ekspedisi': 'J&T Express',
                  'ongkos_kirim_riil_idr': 15000,
                  'durasi_pengiriman_hari': 3,
                  'rating_produk': 4.5,
                  'status_keterlambatan_pengiriman': 'Tepat Waktu',
                },
                {
                  'layanan_ekspedisi': 'SiCepat',
                  'ongkos_kirim_riil_idr': 17000,
                  'durasi_pengiriman_hari': 4,
                  'rating_produk': 4.2,
                  'status_keterlambatan_pengiriman': 'Tepat Waktu',
                },
              ],
            }),
            200,
          );
        default:
          return http.Response('{}', 404);
      }
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: KurirPage(
            initialOrigin: 'Jawa Barat',
            category: 'Kopi & Minuman Olahan',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Pilih J&T Express'));
      await tester.tap(find.text('Pilih J&T Express'));
      await tester.pumpAndSettle();

      final simulation = MerchantData.simulations.value.single;
      expect(simulation.title, 'Cek Kurir Terbaik');
      expect(simulation.origin, 'Jawa Barat');
      expect(simulation.category, 'Kopi & Minuman Olahan');
      expect(simulation.courier, 'J&T Express');
      expect(tester.takeException(), isNull);
    }, () => client);
  });
}
