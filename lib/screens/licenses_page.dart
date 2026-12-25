import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:mitra_kirim/theme/app_theme.dart';

class LicensesPage extends StatefulWidget {
  const LicensesPage({super.key});

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  late final Future<List<_LicensePackage>> _packages = _loadPackages();
  String? _selectedPackage;

  Future<List<_LicensePackage>> _loadPackages() async {
    final entries = await LicenseRegistry.licenses.toList();
    final grouped = <String, List<LicenseEntry>>{};
    for (final entry in entries) {
      final names = entry.packages.toSet();
      if (names.isEmpty) names.add('Lisensi lainnya');
      for (final name in names) {
        grouped.putIfAbsent(name, () => []).add(entry);
      }
    }
    return [
      for (final package in grouped.entries)
        _LicensePackage(name: package.key, entries: package.value),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(title: const Text('Licenses')),
      body: FutureBuilder<List<_LicensePackage>>(
        future: _packages,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Daftar lisensi tidak dapat dimuat.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final packages = snapshot.data!;
          if (_selectedPackage == null ||
              !packages.any((item) => item.name == _selectedPackage)) {
            _selectedPackage = packages.firstOrNull?.name;
          }
          final selected = packages
              .where((item) => item.name == _selectedPackage)
              .firstOrNull;
          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 760) {
                return Row(
                  children: [
                    SizedBox(width: 300, child: _packagePane(packages)),
                    const VerticalDivider(width: 1),
                    Expanded(child: _licenseDetail(selected)),
                  ],
                );
              }
              return Column(
                children: [
                  SizedBox(height: 270, child: _packagePane(packages)),
                  const Divider(height: 1),
                  Expanded(child: _licenseDetail(selected)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _packagePane(List<_LicensePackage> packages) {
    final p = context.palette;
    return Container(
      color: p.surface,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  'Mitra Kirim',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text('1.0.0', style: TextStyle(color: p.muted)),
                const SizedBox(height: 9),
                Text(
                  'Powered by Flutter',
                  style: TextStyle(fontSize: 11, color: p.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              key: const ValueKey('license-package-grid'),
              padding: EdgeInsets.zero,
              itemCount: packages.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 7,
                mainAxisSpacing: 7,
                childAspectRatio: 2.15,
              ),
              itemBuilder: (context, index) {
                final package = packages[index];
                final selected = package.name == _selectedPackage;
                return Material(
                  color: selected ? p.mint : p.surface,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () =>
                        setState(() => _selectedPackage = package.name),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            package.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected ? p.teal : p.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${package.entries.length} ${package.entries.length == 1 ? 'license' : 'licenses'}',
                            maxLines: 1,
                            style: TextStyle(
                              color: p.muted,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _licenseDetail(_LicensePackage? package) {
    final p = context.palette;
    if (package == null) {
      return const Center(child: Text('Tidak ada lisensi untuk ditampilkan.'));
    }
    return ListView(
      key: const ValueKey('license-detail'),
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          package.name,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${package.entries.length} ${package.entries.length == 1 ? 'license' : 'licenses'}.',
          style: TextStyle(fontSize: 12, color: p.muted),
        ),
        const SizedBox(height: 14),
        for (
          var entryIndex = 0;
          entryIndex < package.entries.length;
          entryIndex++
        ) ...[
          if (entryIndex > 0) const Divider(height: 24),
          for (final paragraph in package.entries[entryIndex].paragraphs)
            Padding(
              padding: EdgeInsets.only(
                left: paragraph.indent > 0 ? paragraph.indent * 16 : 0,
                bottom: paragraph.indent == 0 ? 14 : 8,
              ),
              child: SelectableText(
                paragraph.text,
                textAlign: paragraph.indent == LicenseParagraph.centeredIndent
                    ? TextAlign.center
                    : TextAlign.start,
                style: TextStyle(
                  fontSize: paragraph.indent == 0 ? 13 : 11,
                  height: 1.45,
                  fontWeight: paragraph.indent == 0
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _LicensePackage {
  const _LicensePackage({required this.name, required this.entries});

  final String name;
  final List<LicenseEntry> entries;
}
