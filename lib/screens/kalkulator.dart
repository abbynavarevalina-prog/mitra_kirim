import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:mitra_kirim/data/dataset_catalog.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class KalkulatorPage extends StatefulWidget {
  const KalkulatorPage({super.key});

  @override
  State<KalkulatorPage> createState() => _KalkulatorPageState();
}

class _KalkulatorPageState extends State<KalkulatorPage> {
  static const _provinces = DatasetCatalog.sellerProvinces;
  static const _categories = DatasetCatalog.categories;
  final _weightController = TextEditingController(text: '1');
  String _origin = _initialOrigin;
  String _destination = 'Maluku Utara';
  String _category = _initialCategory;
  bool _calculated = false;
  int _weight = 1;
  double _subsidy = 10000;
  String _selectedCourier = '';
  bool _loadingRoute = false;
  Map<String, dynamic>? _routeStats;
  List<_CourierStat> _courierStats = const [];
  String? _routeSuggestion;

  static String get _initialOrigin {
    final province = MerchantData.profile.value.province;
    return _provinces.contains(province) ? province : _provinces.first;
  }

  static String get _initialCategory {
    final category = MerchantData.profile.value.category;
    return _categories.contains(category) ? category : _categories.first;
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final parsedWeight = int.tryParse(_weightController.text.trim());
    if (parsedWeight == null || parsedWeight < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan berat minimal 1 kg.')),
      );
      return;
    }
    setState(() {
      _weight = parsedWeight;
      _calculated = true;
      _loadingRoute = true;
      _routeStats = null;
      _routeSuggestion = null;
      _courierStats = const [];
    });
    await _loadRouteData();

    final record = SavedSimulation(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'Hitung Ongkir & Risiko',
      category: _category,
      origin: _origin,
      destination: _destination,
      courier: _selectedCourier.isEmpty ? '-' : _selectedCourier,
      price: _estimasiOngkir ?? _priceFor(0),
      duration: _estimasiDurasi ?? '5–7 hari',
      detail:
          'Berat $parsedWeight kg • Subsidi ongkir ${_rupiah(_subsidy.round())}.',
      createdAt: DateTime.now(),
    );
    try {
      await MerchantData.addSimulation(record);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hasil dihitung, tetapi gagal disimpan: $error'),
        ),
      );
    }
  }

  String _riskLabel = 'Risiko rendah';
  Color _riskColor = AppColors.teal;

  void _updateRisk(Map<String, dynamic>? stats) {
    final distribusi = stats?['distribusi_risiko_churn'];
    if (distribusi is! Map || distribusi.isEmpty) {
      _riskLabel = 'Risiko rendah';
      _riskColor = AppColors.teal;
      return;
    }
    final total = distribusi.values.fold<num>(0, (sum, v) => sum + (v as num));
    final tinggi = ((distribusi['Tinggi'] ?? 0) + (distribusi['Kritis'] ?? 0)) as num;
    final sedang = (distribusi['Sedang'] ?? 0) as num;
    final pctTinggi = total > 0 ? tinggi / total : 0;
    final pctSedang = total > 0 ? sedang / total : 0;
    if (pctTinggi >= 0.3) {
      _riskLabel = 'Risiko tinggi';
      _riskColor = AppColors.red;
    } else if (pctTinggi + pctSedang >= 0.5) {
      _riskLabel = 'Risiko sedang';
      _riskColor = AppColors.orange;
    } else {
      _riskLabel = 'Risiko rendah';
      _riskColor = AppColors.teal;
    }
  }

  int? get _estimasiOngkir {
    final value = _routeStats?['estimasi_ongkir'] ?? _routeStats?['rata_rata_ongkir'];
    return value is num ? value.round() : null;
  }

  String? get _estimasiDurasi {
    final value = _routeStats?['estimasi_durasi_hari'];
    if (value is! num) return null;
    final rounded = value.roundToDouble();
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '$text hari';
  }

  Future<void> _loadRouteData() async {
    try {
      final routeRes = await ApiService.routeStats(_origin, _destination);
      final txRes = await ApiService.transactions({
        'provinsi_penjual': _origin,
        'provinsi_pembeli': _destination,
        'limit': '500',
      });
      if (!mounted) return;

      Map<String, dynamic>? stats;
      if (routeRes.statusCode == 200) {
        final body = jsonDecode(routeRes.body);
        if (body is Map<String, dynamic> && body['ditemukan'] == true) {
          stats = body;
        }
      }

      final couriers = <String, _CourierStatBuilder>{};
      if (txRes.statusCode == 200) {
        final body = jsonDecode(txRes.body);
        final rows = body is Map ? body['data'] : null;
        if (rows is List) {
          for (final row in rows.whereType<Map<String, dynamic>>()) {
            final name = row['layanan_ekspedisi']?.toString() ?? '';
            if (name.isEmpty) continue;
            final builder = couriers.putIfAbsent(
              name,
              () => _CourierStatBuilder(name),
            );
            builder.add(row);
          }
        }
      }

      final list = couriers.values.map((c) => c.build()).toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      String? suggestion;
      if (stats == null) {
        suggestion = await _suggestDestination();
      }
      if (!mounted) return;

      _updateRisk(stats);
      setState(() {
        _routeStats = stats;
        _courierStats = list;
        _routeSuggestion = suggestion;
        _selectedCourier =
            stats?['kurir_terbaik']?.toString() ??
            (list.isNotEmpty ? list.first.name : '');
        _loadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRoute = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data rute tidak dapat dimuat. Periksa koneksi.'),
        ),
      );
    }
  }

  Future<String?> _suggestDestination() async {
    try {
      final res = await ApiService.transactions({
        'provinsi_penjual': _origin,
        'limit': '500',
      });
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body);
      final rows = body is Map ? body['data'] : null;
      if (rows is! List) return null;
      final counts = <String, int>{};
      for (final row in rows.whereType<Map<String, dynamic>>()) {
        final dest = row['provinsi_pembeli']?.toString() ?? '';
        if (dest.isEmpty || dest == _origin) continue;
        counts[dest] = (counts[dest] ?? 0) + 1;
      }
      if (counts.isEmpty) return null;
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final entry in sorted) {
        if (entry.key != _destination) return entry.key;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  int _priceFor(int courierIndex) {
    final routeMultiplier = _origin == _destination ? 1 : 1.65;
    return ((12000 + courierIndex * 1800) * _weight * routeMultiplier).round();
  }

  String _rupiah(int amount) =>
      'Rp${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(
          title: 'Kalkulator Ongkir & Risiko',
          subtitle: 'Hitung estimasi ongkir & batas subsidi aman.',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _categories)
              ChoiceChip(
                label: Text(item),
                selected: item == _category,
                onSelected: (_) => setState(() {
                  _category = item;
                  _calculated = false;
                }),
                selectedColor: context.themeMint,
                labelStyle: TextStyle(
                  color: item == _category
                      ? context.themePrimary
                      : context.themeMuted,
                  fontSize: 11,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.route_outlined,
                    color: context.themePrimary,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Detail Pengiriman',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      'Provinsi Asal',
                      _origin,
                      _provinces,
                      (value) => setState(() {
                        _origin = value!;
                        _calculated = false;
                      }),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 18, left: 7, right: 7),
                    child: Icon(
                      Icons.arrow_forward,
                      color: context.themePrimary,
                      size: 18,
                    ),
                  ),
                  Expanded(
                    child: _dropdown(
                      'Provinsi Tujuan',
                      _destination,
                      _provinces,
                      (value) => setState(() {
                        _destination = value!;
                        _calculated = false;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              _dropdown(
                'Kategori Produk',
                _category,
                _categories,
                (value) => setState(() {
                  _category = value!;
                  _calculated = false;
                }),
              ),
              const SizedBox(height: 13),
              const Text(
                'Berat Barang (kg)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _weightController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Contoh: 1',
                  suffixText: 'kg',
                ),
              ),
              const SizedBox(height: 15),
              PrimaryButton(
                label: 'Hitung Risiko',
                onPressed: _calculate,
                icon: Icons.calculate_outlined,
              ),
            ],
          ),
        ),
        if (_calculated) ...[
          const SizedBox(height: 15),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Hasil Analisis Rute',
                  trailing: _StatusPill(
                    label: _riskLabel,
                    color: _riskColor == AppColors.teal
                        ? context.themePrimary
                        : _riskColor,
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Ongkir',
                        value: _estimasiOngkir != null
                            ? _rupiah(_estimasiOngkir!)
                            : (_loadingRoute ? 'Memuat…' : '-'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Durasi',
                        value: _estimasiDurasi ??
                            (_loadingRoute ? 'Memuat…' : '-'),
                      ),
                    ),
                  ],
                ),
                if (!_loadingRoute && _routeStats == null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.orange.withValues(alpha: .3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: AppColors.orange,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _routeSuggestion == null
                                    ? 'Tidak ada data historis untuk rute $_origin → $_destination.'
                                    : 'Belum ada data untuk rute ini. Tujuan terbanyak dari $_origin adalah $_routeSuggestion.',
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: context.themeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_routeSuggestion != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                setState(
                                  () => _destination = _routeSuggestion!,
                                );
                                _loadRouteData();
                              },
                              child: Text('Pakai $_routeSuggestion'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.themeSubtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: AppColors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tarif merupakan estimasi. Harga akhir dapat berubah mengikuti kebijakan kurir.',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: context.themeMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          AppCard(
            child: Column(
              children: [
                const SectionTitle('Kurir Terbaik'),
                const SizedBox(height: 6),
                if (_loadingRoute)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_courierStats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Tidak ada data kurir untuk rute ini.',
                      style: TextStyle(color: context.themeMuted, fontSize: 11),
                    ),
                  )
                else
                  for (final stat in _courierStats)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _CourierRow(
                        name: stat.name,
                        price: _rupiah(stat.avgPrice.round()),
                        selected: stat.name == _selectedCourier,
                        duration: '${stat.avgDuration.toStringAsFixed(1)} hari',
                        subtitle:
                            '${stat.count} kirim • rating ${stat.rating.toStringAsFixed(1)} • ${stat.onTimePercent.round()}% tepat waktu',
                        isBest: stat.name == _routeStats?['kurir_terbaik'],
                        onTap: () =>
                            setState(() => _selectedCourier = stat.name),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Simulasi What-If',
                  trailing: Icon(
                    Icons.tune,
                    color: context.themePrimary,
                    size: 19,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Geser untuk melihat dampak subsidi terhadap margin.',
                  style: TextStyle(color: context.themeMuted, fontSize: 12),
                ),
                Slider(
                  value: _subsidy,
                  min: 0,
                  max: 25000,
                  divisions: 10,
                  label: _rupiah(_subsidy.round()),
                  onChanged: (value) => setState(() => _subsidy = value),
                  activeColor: context.themePrimary,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rp0',
                      style: TextStyle(color: context.themeMuted, fontSize: 10),
                    ),
                    Flexible(
                      child: Text(
                        'Subsidi ongkir   ${_rupiah(_subsidy.round())}',
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.themePrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      'Rp25.000',
                      style: TextStyle(color: context.themeMuted, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey(value),
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          ),
          items: options
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.themeSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: context.themeMuted, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: context.themeText,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CourierStat {
  const _CourierStat({
    required this.name,
    required this.avgPrice,
    required this.avgDuration,
    required this.rating,
    required this.onTimePercent,
    required this.count,
  });

  final String name;
  final double avgPrice;
  final double avgDuration;
  final double rating;
  final double onTimePercent;
  final int count;
}

class _CourierStatBuilder {
  _CourierStatBuilder(this.name);

  final String name;
  int _count = 0;
  double _priceSum = 0;
  double _durationSum = 0;
  double _ratingSum = 0;
  int _onTime = 0;

  void add(Map<String, dynamic> row) {
    _count++;
    final price = row['ongkos_kirim_riil_idr'];
    if (price is num) _priceSum += price.toDouble();
    final duration = row['durasi_pengiriman_hari'];
    if (duration is num) _durationSum += duration.toDouble();
    final rating = row['rating_produk'];
    if (rating is num) _ratingSum += rating.toDouble();
    if (row['status_keterlambatan_pengiriman'] == 'Tepat Waktu') _onTime++;
  }

  _CourierStat build() => _CourierStat(
    name: name,
    avgPrice: _count > 0 ? _priceSum / _count : 0,
    avgDuration: _count > 0 ? _durationSum / _count : 0,
    rating: _count > 0 ? _ratingSum / _count : 0,
    onTimePercent: _count > 0 ? _onTime / _count * 100 : 0,
    count: _count,
  );
}

class _CourierRow extends StatelessWidget {
  const _CourierRow({
    required this.name,
    required this.price,
    required this.duration,
    required this.subtitle,
    required this.isBest,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String price;
  final String duration;
  final String subtitle;
  final bool isBest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkTheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (isDark
                      ? AppColors.darkPrimary.withValues(alpha: .16)
                      : AppColors.mint.withValues(alpha: .65))
                : (isDark ? AppColors.darkSurface : AppColors.cream),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: selected ? context.themePrimary : AppColors.orange,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isBest) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.themePrimary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Terbaik',
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkBackground
                                    : Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Estimasi $duration',
                      style: TextStyle(
                        fontSize: 10,
                        color: context.themeMuted,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9,
                        color: context.themeMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price,
                style: TextStyle(
                  color: context.themePrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
