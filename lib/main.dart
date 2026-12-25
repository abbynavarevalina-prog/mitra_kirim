import 'package:flutter/material.dart';

import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/screens/app_shell.dart';
import 'package:mitra_kirim/screens/auth.dart';
import 'package:mitra_kirim/screens/splash.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.init(); // muat token login yang tersimpan
  await MerchantData.init();
  runApp(const MitraKirimApp());
}

class MitraKirimApp extends StatelessWidget {
  const MitraKirimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.isDark,
      builder: (context, isDark, _) {
        return MaterialApp(
          title: 'Mitra Kirim',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const SplashScreen(),
          routes: {
            '/login': (_) => const AuthPage(),
            '/register': (_) => const AuthPage(initialView: 'register'),
            '/forgot-password': (_) => const AuthPage(initialView: 'forgot'),
            '/home': (_) => const AppShell(),
          },
        );
      },
    );
  }
}
