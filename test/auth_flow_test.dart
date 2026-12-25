import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
    expect(
      find.byKey(const ValueKey('auth-brand-package-image')),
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
    expect(find.text('Masukkan email'), findsOneWidget);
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
    expect(
      find.byKey(const ValueKey('auth-brand-package-image')),
      findsOneWidget,
    );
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
    expect(find.text('Email atau nomor HP wajib diisi'), findsOneWidget);
  });

  testWidgets('valid login explains that the backend is not connected', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage()));

    expect(find.text('Masukkan email'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'mitra@example.com',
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

  testWidgets('forgot password route shows the OTP preview flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
    expect(find.byKey(const ValueKey('otp-security-image')), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.text('Metode Pengiriman Kode'), findsNothing);
    expect(find.text('Email'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.text('Kirim Kode OTP'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'mitra@example.com',
    );
    await tester.ensureVisible(find.text('Kirim Kode OTP'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kirim Kode OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau kode verifikasi'), findsOneWidget);
    expect(find.textContaining('OTP tidak dikirim'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextFormField).first, '123');
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
    await tester.tap(
      find.widgetWithText(FilledButton, 'Simpan Kata Sandi Baru'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Kode belum sesuai. Masukkan 1234 untuk uji coba.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<InputDecorator>(
            find.descendant(
              of: find.byType(TextFormField).first,
              matching: find.byType(InputDecorator),
            ),
          )
          .decoration
          .errorText,
      isNull,
    );
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextFormField).first, '1234');
    ScaffoldMessenger.of(tester.element(find.byType(AuthPage)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
    await tester.tap(
      find.widgetWithText(FilledButton, 'Simpan Kata Sandi Baru'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Kata sandi belum diubah.'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

  testWidgets('OTP reset form scrolls on short desktop-height screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1066, 363);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AuthPage(initialView: 'forgot')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'mitra@example.com',
    );
    await tester.ensureVisible(find.text('Kirim Kode OTP'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kirim Kode OTP'));
    await tester.pumpAndSettle();

    expect(find.text('Pratinjau kode verifikasi'), findsOneWidget);
    expect(find.text('Simpan Kata Sandi Baru'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan Kata Sandi Baru'));
    expect(
      tester.getRect(find.text('Simpan Kata Sandi Baru')).bottom,
      lessThanOrEqualTo(tester.view.physicalSize.height),
    );
    expect(tester.takeException(), isNull);
  });
}
