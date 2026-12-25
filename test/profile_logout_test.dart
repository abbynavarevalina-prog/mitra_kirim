import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/screens/auth.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/screens/profil.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'profile photo and display settings persist across logout and login',
    () async {
      SharedPreferences.setMockInitialValues({});
      await MerchantData.init();
      await MerchantData.activateAccount('budi@example.com');
      await MerchantData.updateProfile(
        MerchantData.profile.value.copyWith(
          photoBase64: 'local-photo-data',
          avatarKey: 'green',
          photoSize: 72,
          photoScale: 1.2,
        ),
      );

      await MerchantData.deactivateAccount();
      await MerchantData.activateAccount(
        'budi@example.com',
        serverProfile: {'nama_toko': 'Kopi Senja', 'foto_toko': ''},
      );

      expect(MerchantData.profile.value.photoBase64, 'local-photo-data');
      expect(MerchantData.profile.value.avatarKey, 'green');
      expect(MerchantData.profile.value.photoSize, 72);
      expect(MerchantData.profile.value.photoScale, 1.2);
      expect(MerchantData.profile.value.shopName, 'Kopi Senja');
    },
  );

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

  testWidgets('about dialog explains the main Mitra Kirim features', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();
    await MerchantData.activateAccount('budi@example.com');

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProfilPage())),
    );
    await tester.pumpAndSettle();
    final aboutButton = find.text('Tentang Mitra Kirim');
    await tester.dragUntilVisible(
      aboutButton,
      find.byType(Scrollable).first,
      const Offset(0, -350),
    );
    await tester.tap(aboutButton);
    await tester.pumpAndSettle();

    expect(find.text('Fitur utama'), findsOneWidget);
    expect(find.text('Cek kurir dan ongkir'), findsOneWidget);
    expect(find.text('Kalkulator pengiriman'), findsOneWidget);
    expect(find.text('Eksplorasi data'), findsOneWidget);
    expect(find.text('Asisten Mitra Kirim'), findsOneWidget);
    expect(find.text('Profil dan riwayat'), findsOneWidget);
  });

  testWidgets('profile initially shows five simulations with show-all action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({});
    await MerchantData.init();
    await MerchantData.activateAccount('budi@example.com');
    for (var index = 1; index <= 6; index++) {
      await MerchantData.addSimulation(
        SavedSimulation(
          id: 'simulation-$index',
          title: 'Simulasi $index',
          category: 'Kopi',
          origin: 'Asal $index',
          destination: 'Tujuan $index',
          courier: 'Kurir',
          price: 10000,
          duration: '1 hari',
          detail: 'Detail $index',
          createdAt: DateTime(2026, 12, index),
        ),
      );
    }

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ProfilPage())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asal 6 → Tujuan 6'), findsOneWidget);
    expect(find.text('Asal 1 → Tujuan 1'), findsNothing);
    final showAll = find.text('Tampilkan semua riwayat (6)');
    await tester.tap(showAll);
    await tester.pumpAndSettle();

    expect(find.text('Asal 1 → Tujuan 1'), findsOneWidget);
    expect(find.text('Tampilkan lebih sedikit'), findsOneWidget);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
