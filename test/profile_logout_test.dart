import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/screens/auth.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/screens/profil.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('profile shows owner details and saved simulation details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();
    await MerchantData.activateAccount(
      'budi@example.com',
      serverProfile: {
        'nama_lengkap': 'Budi',
        'nama_toko': 'Kopi Senja',
        'kategori_produk': 'Kopi & Minuman Olahan',
        'provinsi_asal': 'Jawa Barat',
      },
    );
    await MerchantData.addSimulation(
      SavedSimulation(
        id: 'simulation-1',
        title: 'Hitung Ongkir & Risiko',
        category: 'Kopi & Minuman Olahan',
        origin: 'Jawa Barat',
        destination: 'Maluku Utara',
        courier: 'J&T Express',
        price: 19800,
        duration: '5–7 hari',
        detail: 'Berat 1 kg.',
        createdAt: DateTime(2026, 12, 19),
      ),
    );

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProfilPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kopi Senja'), findsOneWidget);
    expect(find.text('Pemilik: Budi'), findsOneWidget);
    expect(find.text('Jawa Barat • Kopi & Minuman Olahan'), findsOneWidget);
    await tester.ensureVisible(find.text('Jawa Barat → Maluku Utara'));
    await tester.tap(find.text('Jawa Barat → Maluku Utara'));
    await tester.pumpAndSettle();
    expect(find.text('Hitung Ongkir & Risiko'), findsOneWidget);
    expect(find.textContaining('J&T Express'), findsOneWidget);
  });

  testWidgets('logout clears the saved token and opens the login page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'mitra_kirim_token': 'saved-token',
    });
    await ApiService.init();

    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: ProfilPage()),
        routes: {'/login': (_) => const AuthPage()},
      ),
    );

    await tester.dragUntilVisible(
      find.text('Keluar dari Akun'),
      find.byType(Scrollable).first,
      const Offset(0, -400),
    );
    await tester.tap(find.text('Keluar dari Akun'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
    expect(ApiService.token, isNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.containsKey('mitra_kirim_token'), isFalse);
  });
}
