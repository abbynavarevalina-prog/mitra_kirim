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
  static const _pageCount = 5;

  int _selectedIndex = 0;
  final Set<int> _visited = {0};
  final List<Widget?> _pageCache = List.filled(_pageCount, null);

  void _goTo(int index) {
    setState(() {
      _selectedIndex = index;
      _visited.add(index);
    });
  }

  Widget _pageAt(int index) {
    return _pageCache[index] ??= switch (index) {
      0 => BerandaPage(onOpenCalculator: () => _goTo(1)),
      1 => const KalkulatorPage(),
      2 => const EksporPage(),
      3 => const AsistenPage(),
      4 => const ProfilPage(),
      _ => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            for (var i = 0; i < _pageCount; i++)
              _visited.contains(i) ? _pageAt(i) : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _goTo,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        indicatorColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkPrimary.withValues(alpha: .18)
            : AppColors.mint,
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
