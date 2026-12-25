import 'package:flutter/material.dart';

import 'package:mitra_kirim/screens/asisten.dart';
import 'package:mitra_kirim/screens/beranda.dart';
import 'package:mitra_kirim/screens/ekspor.dart';
import 'package:mitra_kirim/screens/kalkulator.dart';
import 'package:mitra_kirim/screens/profil.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pages = [
      BerandaPage(onOpenCalculator: () => setState(() => _selectedIndex = 1)),
      const KalkulatorPage(),
      const EksporPage(),
      const AsistenPage(),
      const ProfilPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.mint,
        height: 68,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Kalkulator'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Ekspor'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'Asisten'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
