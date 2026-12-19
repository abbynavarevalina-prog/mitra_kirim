import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_shell.dart';
import 'app_theme.dart';
import 'auth.dart';
import 'merchant_data.dart';
import 'splash.dart';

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
    return MaterialApp(
      title: 'Mitra Kirim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const AuthPage(),
        '/register': (_) => const AuthPage(initialView: 'register'),
        '/forgot-password': (_) => const AuthPage(initialView: 'forgot'),
        '/home': (_) => const AppShell(),
      },
    );
  }
}
