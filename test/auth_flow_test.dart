import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mitra_kirim/screens/auth.dart';
import 'package:mitra_kirim/main.dart';

void main() {
  testWidgets('splash opens the login page', (tester) async {
    await tester.pumpWidget(const MitraKirimApp());

    expect(find.text('Mitra Kirim'), findsOneWidget);
    expect(find.text('Selamat Datang Kembali'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
  });

  testWidgets('login layout adapts between desktop and mobile widths', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: AuthPage()));
    await tester.pumpAndSettle();
    expect(
      find.text('Usaha tumbuh, pengiriman tetap terkendali.'),
      findsOneWidget,
    );
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      find.text('Usaha tumbuh, pengiriman tetap terkendali.'),
      findsNothing,
    );
    expect(find.text('Mitra Kirim'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1440, 1000);
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      const MaterialApp(
        home: AuthPage(key: ValueKey('forgot'), initialView: 'forgot'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Kami bantu pulihkan akses toko UMKM Anda dengan aman.'),
      findsOneWidget,
    );
    expect(find.text('Akses akunmu bisa dipulihkan.'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('Lupa Kata Sandi'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login form links to registration and validates input', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: const AuthPage(),
        routes: {'/register': (_) => const AuthPage(initialView: 'register')},
      ),
    );

    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Mitra'), findsOneWidget);
    expect(find.text('Masukkan nama lengkap'), findsOneWidget);
    expect(find.text('Masukkan nama toko UMKM'), findsOneWidget);
    expect(find.text('Pilih kategori'), findsOneWidget);
    expect(find.text('Pilih provinsi'), findsOneWidget);
    expect(find.text('Masukkan email Gmail'), findsOneWidget);
    expect(find.text('Minimal 8 karakter'), findsOneWidget);
    expect(find.text('Lanjut'), findsNothing);
    expect(find.text('Langkah 1 dari 2 • Data pemilik dan toko'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
    expect(find.text('Pilih provinsi asal toko'), findsNothing);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1440, 640);
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Mitra'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Buat Akun Mitra')).dy, greaterThan(60));
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 640);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat Datang Kembali'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Email Gmail wajib diisi'), findsOneWidget);
  });

  testWidgets('valid login explains that the backend is not connected', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    expect(find.text('Masukkan email Gmail'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'mitra@gmail.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tampilan siap. Autentikasi belum aktif karena backend FastAPI belum terhubung.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('forgot password requests OTP and resets the password', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      switch (request.url.path) {
        case '/api/auth/forgot-password':
          if (body['email'] == 'mitra@gmail.com') {
            return http.Response(
              jsonEncode({'pesan': 'Kode OTP dibuat', 'otp': '483920'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Email tidak terdaftar'}),
            404,
          );
        case '/api/auth/reset-password':
          if (body['otp'] == '483920') {
            return http.Response(
              jsonEncode({'pesan': 'Kata sandi berhasil diubah'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Kode OTP salah'}),
            400,
          );
        default:
          return http.Response('{}', 404);
      }
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: const AuthPage(),
          routes: {
            '/forgot-password': (_) => const AuthPage(initialView: 'forgot'),
          },
        ),
      );

      await tester.ensureVisible(find.text('Lupa kata sandi?'));
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim Kode Verifikasi'), findsOneWidget);
      expect(find.text('Kirim Kode OTP'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.takeException(), isNull);

      // Email tidak terdaftar → error dari backend, tetap di step 1
      await tester.enterText(
        find.byType(TextFormField).first,
        'baru@gmail.com',
      );
      await tester.ensureVisible(find.text('Kirim Kode OTP'));
      await tester.tap(find.widgetWithText(FilledButton, 'Kirim Kode OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Email tidak terdaftar'), findsOneWidget);
      expect(find.text('Kirim Kode Verifikasi'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsNothing);

      // Email terdaftar → OTP dari backend tampil di layar
      await tester.enterText(
        find.byType(TextFormField).first,
        'mitra@gmail.com',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Kirim Kode OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Kode OTP kamu'), findsOneWidget);
      expect(find.text('483920'), findsOneWidget);
      expect(find.text('Kode Verifikasi (6 Digit)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // OTP salah → error inline + pesan backend
      await tester.enterText(find.byType(TextFormField).first, '000000');
      await tester.enterText(find.byType(TextFormField).at(1), 'passwordBaru1');
      await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
      await tester.tap(
        find.widgetWithText(FilledButton, 'Simpan Kata Sandi Baru'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Kode OTP salah atau sudah kedaluwarsa.'),
        findsOneWidget,
      );
      expect(find.text('Kode OTP salah'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // OTP benar → password diganti, kembali ke halaman login
      await tester.enterText(find.byType(TextFormField).first, '483920');
      await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
      await tester.tap(
        find.widgetWithText(FilledButton, 'Simpan Kata Sandi Baru'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Selamat Datang Kembali'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => client);
  });

  testWidgets(
    'forgot password hides its banner and scrolls with the keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(390, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(390, 640),
              viewInsets: EdgeInsets.only(bottom: 300),
            ),
            child: AuthPage(initialView: 'forgot'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lupa Kata Sandi'), findsOneWidget);
      expect(
        find.text('Kami bantu pulihkan akses toko UMKM Anda dengan aman.'),
        findsNothing,
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
