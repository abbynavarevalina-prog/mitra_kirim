import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/api_service.dart';
import 'package:mitra_kirim/auth.dart';
import 'package:mitra_kirim/profil.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
