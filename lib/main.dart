import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'app_theme.dart';
import 'splash.dart';

void main() {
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
      routes: {'/home': (_) => const AppShell()},
    );
  }
}
