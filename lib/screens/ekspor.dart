import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:mitra_kirim/data/dataset_catalog.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class EksporPage extends StatefulWidget {
  const EksporPage({super.key});

  @override
  State<EksporPage> createState() => _EksporPageState();
}

class _EksporPageState extends State<EksporPage> {
  String? _kategori;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _charts;
  List<Map<String, dynamic>> _reviews = const [];
  List<_MapRegionSummary> _mapRegions = const [];
  String? _selectedMapRegion;
  String? _provinceError;

  @override
  void initState() {
    super.initState();
    _kategori = MerchantData.profile.value.category.isEmpty
        ? null
        : MerchantData.profile.value.category;
    _load();
  }

  Map<String, String>? get _query {
    final category = _kategori;
    if (category == null || category.isEmpty) return null;
    return {'kategori': category};
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final chartsRes = await ApiService.charts(_query);
      final reviewsRes = await ApiService.reviews({...?_query, 'limit': '5'});
      final transactionsRes = await ApiService.transactions({
        ...?_query,
        'limit': '500',
      });
      if (!mounted) return;

      if (chartsRes.statusCode != 200) {
        setState(() {
          _loading = false;
          _error =
              'Data grafik tidak dapat dimuat (HTTP ${chartsRes.statusCode}).';
        });
        return;
      }

      final chartsBody = jsonDecode(chartsRes.body);
      final reviewsBody = reviewsRes.statusCode == 200
          ? jsonDecode(reviewsRes.body)
          : <dynamic>[];
      final transactionsBody = transactionsRes.statusCode == 200
          ? jsonDecode(transactionsRes.body)
          : null;
      final transactionRows =
          transactionsBody is Map && transactionsBody['data'] is List
          ? (transactionsBody['data'] as List)
                .whereType<Map<String, dynamic>>()
                .toList()
          : const <Map<String, dynamic>>[];
      final provinces = _summarizeProvinces(transactionRows);
      final regions = _summarizeMapRegions(provinces);

      setState(() {
        _charts = chartsBody is Map<String, dynamic> ? chartsBody : null;
        _reviews = reviewsBody is List
            ? reviewsBody.whereType<Map<String, dynamic>>().toList()
            : const [];
        _mapRegions = regions;
        _provinceError = transactionsRes.statusCode == 200
            ? (regions.isEmpty ? 'Belum ada data rating provinsi.' : null)
            : 'Data rating provinsi tidak dapat dimuat (HTTP ${transactionsRes.statusCode}).';
        if (!_mapRegions.any((item) => item.name == _selectedMapRegion)) {
          _selectedMapRegion = _mapRegions.firstOrNull?.name;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Tidak bisa terhubung ke server.';
      });
    }
  }

  // ---------- Parsing helper ----------

  List<_ProvinceSummary> _summarizeProvinces(List<Map<String, dynamic>> rows) {
    final grouped = <String, _ProvinceSummaryBuilder>{};
    for (final row in rows) {
      final province = row['provinsi_penjual']?.toString().trim() ?? '';
      if (province.isEmpty) continue;
      grouped
          .putIfAbsent(province, () => _ProvinceSummaryBuilder(province))
          .add(row);
    }
    return grouped.values.map((item) => item.build()).toList()
      ..sort((a, b) => a.province.compareTo(b.province));
  }

  List<_MapRegionSummary> _summarizeMapRegions(
    List<_ProvinceSummary> provinces,
  ) {
    const regionProvinces = <String, List<String>>{
      'Sumatra': [
        'Aceh',
        'Bengkulu',
        'Jambi',
        'Kep. Bangka Belitung',
        'Kepulauan Bangka Belitung',
        'Kepulauan Riau',
        'Lampung',
        'Riau',
        'Sumatera Barat',
        'Sumatera Selatan',
        'Sumatera Utara',
      ],
      'Jawa': [
        'Banten',
        'DI Yogyakarta',
        'DKI Jakarta',
        'Jawa Barat',
        'Jawa Tengah',
        'Jawa Timur',
      ],
      'Bali & NTB': ['Bali', 'Nusa Tenggara Barat'],
      'NTT': ['Nusa Tenggara Timur'],
      'Kalimantan': [
        'Kalimantan Barat',
        'Kalimantan Selatan',
        'Kalimantan Tengah',
        'Kalimantan Timur',
        'Kalimantan Utara',
      ],
      'Sulawesi': [
        'Gorontalo',
        'Sulawesi Barat',
        'Sulawesi Selatan',
        'Sulawesi Tengah',
        'Sulawesi Tenggara',
        'Sulawesi Utara',
      ],
      'Maluku Utara': ['Maluku', 'Maluku Utara'],
      'Papua': [
        'Papua',
        'Papua Barat',
        'Papua Barat Daya',
        'Papua Pegunungan',
        'Papua Selatan',
        'Papua Tengah',
      ],
    };
    final byProvince = {
      for (final province in provinces) province.province: province,
    };
    return [
      for (final entry in regionProvinces.entries)
        if (entry.value.any(byProvince.containsKey))
          _MapRegionSummary.fromProvinces(
            name: entry.key,
            provinces: [for (final name in entry.value) ?byProvince[name]],
          ),
    ];
  }

  Map<String, num> _dist(String key) {
    final raw = _charts?[key];
    if (raw is! List) return {};
    final result = <String, num>{};
    for (final item in raw) {
      if (item is List && item.length >= 2) {
        result[item[0].toString()] = item[1] is num ? item[1] as num : 0;
      }
    }
    return result;
  }

  List<List<num>> _scatter() {
    final raw = _charts?['scatter_durasi_rating'];
    if (raw is! List) return const [];
    return raw
        .whereType<List>()
        .map((p) => p.whereType<num>().toList())
        .where((p) => p.length >= 2)
        .toList();
  }

  /// Rata-rata rating per bucket durasi: 1–3, 3–5, 5–7, >7 hari.
  List<({String label, double value, Color color})> _durasiRating() {
    const buckets = [
      (label: '1–3 hari', max: 3.0, color: AppColors.teal),
      (label: '3–5 hari', max: 5.0, color: AppColors.teal),
      (label: '5–7 hari', max: 7.0, color: AppColors.orange),
      (label: '> 7 hari', max: double.infinity, color: AppColors.red),
    ];
    final sums = List<double>.filled(buckets.length, 0);
    final counts = List<int>.filled(buckets.length, 0);
    for (final point in _scatter()) {
      final durasi = point[0].toDouble();
      final rating = point[1].toDouble();
      for (var i = 0; i < buckets.length; i++) {
        if (durasi <= buckets[i].max) {
          sums[i] += rating;
          counts[i]++;
          break;
        }
      }
    }
    return [
      for (var i = 0; i < buckets.length; i++)
        (
          label: buckets[i].label,
          value: counts[i] > 0 ? sums[i] / counts[i] : 0,
          color: buckets[i].color,
        ),
    ];
  }

  List<({String label, double percent, Color color})> _churnLegend() {
    final dist = _dist('per_risiko_churn');
    final total = dist.values.fold<num>(0, (sum, v) => sum + v);
    if (total == 0) return const [];
    Color colorFor(String key) => switch (key) {
      'Rendah' || 'Low' => AppColors.teal,
      'Sedang' || 'Medium' => AppColors.orange,
      _ => AppColors.red,
    };
    return [
      for (final entry in dist.entries)
        (
          label: '${entry.key} ${(entry.value / total * 100).round()}%',
          percent: entry.value / total,
          color: colorFor(entry.key),
        ),
    ];
  }

  double get _churnHighShare {
    final dist = _dist('per_risiko_churn');
    final total = dist.values.fold<num>(0, (sum, v) => sum + v);
    if (total == 0) return 0;
    final high = dist.entries
        .where((e) => e.key != 'Rendah' && e.key != 'Low')
        .fold<num>(0, (sum, e) => sum + e.value);
    return high / total;
  }

  Future<void> _copyReport() async {
    final total = _charts?['total'] ?? 0;
    final kategoriCount = _dist('per_kategori').length;
    final report =
        'Mitra Kirim - Ringkasan Ekspor Data\n'
        'Kategori: ${_kategori ?? 'Semua kategori'}\n'
        'Transaksi: $total\n'
        'Kategori terfilter: $kategoriCount\n'
        'Sumber: data/transaksi.csv via API';
    await Clipboard.setData(ClipboardData(text: report));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan laporan disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = _charts?['total'];
    final durasiRating = _durasiRating();
    final churnLegend = _churnLegend();
    final selectedMapRegion = _mapRegions
        .where((item) => item.name == _selectedMapRegion)
        .firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(
          title: 'Eksplor Data',
          subtitle:
              'Pola pengiriman, rating provinsi, dan ulasan pelanggan UMKM.',
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '📊  Wawasan Nusantara',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.mint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Live 2026',
                      style: TextStyle(
                        color: p.teal,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Data agregat pengiriman UMKM Indonesia',
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: _SummaryStat(
                      value: _loading ? '…' : '${_dist('per_kategori').length}',
                      label: 'Kategori',
                    ),
                  ),
                  Expanded(
                    child: _SummaryStat(
                      value: _loading ? '…' : '${_dist('per_kurir').length}',
                      label: 'Kurir',
                    ),
                  ),
                  Expanded(
                    child: _SummaryStat(
                      value: _loading || total is! num ? '…' : total.toString(),
                      label: 'Transaksi',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: const Text('Semua kategori'),
              selected: _kategori == null,
              onSelected: (_) {
                setState(() => _kategori = null);
                _load();
              },
              backgroundColor: p.surface,
              selectedColor: p.buttonTeal,
              labelStyle: TextStyle(
                fontSize: 10,
                color: _kategori == null ? Colors.white : p.muted,
              ),
              side: _kategori == null
                  ? BorderSide.none
                  : BorderSide(color: p.line),
            ),
            for (final item in DatasetCatalog.categories)
              ChoiceChip(
                label: Text(item, style: const TextStyle(fontSize: 10)),
                selected: _kategori == item,
                onSelected: (_) {
                  setState(() => _kategori = item);
                  _load();
                },
                backgroundColor: p.surface,
                selectedColor: p.buttonTeal,
                labelStyle: TextStyle(
                  fontSize: 10,
                  color: _kategori == item ? Colors.white : p.muted,
                ),
                side: _kategori == item
                    ? BorderSide.none
                    : BorderSide(color: p.line),
              ),
          ],
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 12),
            ),
          )
        else ...[
          const SizedBox(height: 13),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Durasi vs Rating',
                  trailing: Icon(Icons.query_stats, color: p.teal),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rating rata-rata per bucket lama kirim',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
                const SizedBox(height: 12),
                for (final bar in durasiRating)
                  _RatingBar(
                    label: bar.label,
                    value: bar.value,
                    color: bar.color,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Distribusi Risiko Churn',
                  trailing: Icon(Icons.pie_chart_outline, color: p.red),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      width: 110,
                      height: 110,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 94,
                            height: 94,
                            child: CircularProgressIndicator(
                              value: _churnHighShare.clamp(0.0, 1.0),
                              strokeWidth: 13,
                              backgroundColor: p.red.withValues(
                                alpha: .75,
                              ),
                              color: p.orange,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(_churnHighShare * 100).round()}%',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'Risiko',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final legend in churnLegend) ...[
                            _Legend(color: legend.color, label: legend.label),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Peta Rating Provinsi',
                  trailing: Icon(Icons.map_outlined, color: p.teal),
                ),
                const SizedBox(height: 4),
                if (_loading)
                  const LinearProgressIndicator()
                else if (_provinceError != null)
                  Text(
                    _provinceError!,
                    style: TextStyle(
                      color: p.muted,
                      fontSize: 11,
                    ),
                  )
                else ...[
                  if (selectedMapRegion != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${selectedMapRegion.name}  •  Rating ${selectedMapRegion.averageRating?.toStringAsFixed(1) ?? '—'}  •  Ongkir rata-rata ${_formatRupiah(selectedMapRegion.averageShipping)}',
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _IndonesiaRatingMap(
                        regions: _mapRegions,
                        selectedRegion: _selectedMapRegion,
                        onRegionSelected: (name) =>
                            setState(() => _selectedMapRegion = name),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      _Legend(color: Color(0xFF168277), label: 'Rating ≥ 4.3'),
                      _Legend(
                        color: Color(0xFFEEA344),
                        label: 'Rating 4.0–4.2',
                      ),
                      _Legend(color: Color(0xFFD96A75), label: 'Rating < 4.0'),
                    ],
                  ),
                  if (selectedMapRegion != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      '${selectedMapRegion.transactions} transaksi • Ketuk pulau untuk melihat wilayah lain.',
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SectionTitle('Ulasan Terbaru'),
          const SizedBox(height: 8),
          if (_reviews.isEmpty)
            Text(
              'Belum ada ulasan untuk filter ini.',
              style: TextStyle(color: p.muted, fontSize: 12),
            )
          else
            for (final row in _reviews) ...[
              _ReviewCard(review: _reviewFromRow(row)),
              const SizedBox(height: 8),
            ],
          OutlinedButton.icon(
            onPressed: _copyReport,
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Salin Ringkasan Data'),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.teal,
              side: BorderSide(color: p.teal),
            ),
          ),
        ],
      ],
    );
  }

  _Review _reviewFromRow(Map<String, dynamic> row) {
    final rating = row['rating_produk'];
    final score = rating is num ? rating.toDouble() : 0;
    final seller = row['provinsi_penjual']?.toString() ?? '';
    final buyer = row['provinsi_pembeli']?.toString() ?? '';
    final category = row['kategori_produk']?.toString() ?? '';
    final initials = category.isEmpty
        ? 'UK'
        : category
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .take(2)
              .map((w) => w[0])
              .join()
              .toUpperCase();
    return _Review(
      initials,
      score.toStringAsFixed(1),
      '$seller → $buyer',
      row['teks_ulasan_konsumen']?.toString() ?? '',
      score >= 4 ? 'Positif' : 'Negatif',
    );
  }
}

class _ProvinceSummary {
  const _ProvinceSummary({
    required this.province,
    required this.transactions,
    required this.averageRating,
    required this.averageShipping,
  });

  final String province;
  final int transactions;
  final double? averageRating;
  final double? averageShipping;
}

class _ProvinceSummaryBuilder {
  _ProvinceSummaryBuilder(this.province);

  final String province;
  int _transactions = 0;
  double _ratingTotal = 0;
  int _ratingCount = 0;
  double _shippingTotal = 0;
  int _shippingCount = 0;

  void add(Map<String, dynamic> row) {
    _transactions++;
    final rating = row['rating_produk'];
    if (rating is num) {
      _ratingTotal += rating.toDouble();
      _ratingCount++;
    }
    final shipping = row['ongkos_kirim_riil_idr'];
    if (shipping is num) {
      _shippingTotal += shipping.toDouble();
      _shippingCount++;
    }
  }

  _ProvinceSummary build() => _ProvinceSummary(
    province: province,
    transactions: _transactions,
    averageRating: _ratingCount == 0 ? null : _ratingTotal / _ratingCount,
    averageShipping: _shippingCount == 0
        ? null
        : _shippingTotal / _shippingCount,
  );
}

class _MapRegionSummary {
  const _MapRegionSummary({
    required this.name,
    required this.transactions,
    required this.averageRating,
    required this.averageShipping,
  });

  factory _MapRegionSummary.fromProvinces({
    required String name,
    required List<_ProvinceSummary> provinces,
  }) {
    var transactions = 0;
    var ratingTotal = 0.0;
    var ratingTransactions = 0;
    var shippingTotal = 0.0;
    var shippingTransactions = 0;
    for (final province in provinces) {
      final count = province.transactions;
      transactions += count;
      if (province.averageRating case final rating?) {
        ratingTotal += rating * count;
        ratingTransactions += count;
      }
      if (province.averageShipping case final shipping?) {
        shippingTotal += shipping * count;
        shippingTransactions += count;
      }
    }
    return _MapRegionSummary(
      name: name,
      transactions: transactions,
      averageRating: ratingTransactions == 0
          ? null
          : ratingTotal / ratingTransactions,
      averageShipping: shippingTransactions == 0
          ? null
          : shippingTotal / shippingTransactions,
    );
  }

  final String name;
  final int transactions;
  final double? averageRating;
  final double? averageShipping;
}

class _IndonesiaRatingMap extends StatelessWidget {
  const _IndonesiaRatingMap({
    required this.regions,
    required this.selectedRegion,
    required this.onRegionSelected,
  });

  final List<_MapRegionSummary> regions;
  final String? selectedRegion;
  final ValueChanged<String> onRegionSelected;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 340 / 130,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            key: const ValueKey('interactive-rating-map'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final point = Offset(
                details.localPosition.dx * 340 / size.width,
                details.localPosition.dy * 130 / size.height,
              );
              for (final shape in _mapShapes.reversed) {
                if (_containsPoint(shape.points, point)) {
                  onRegionSelected(shape.name);
                  break;
                }
              }
            },
            child: CustomPaint(
              size: size,
              painter: _IndonesiaRatingPainter(
                regions: regions,
                selectedRegion: selectedRegion,
              ),
            ),
          );
        },
      ),
    );
  }

  static const _mapShapes = <_MapShape>[
    _MapShape(
      name: 'Sumatra',
      points: [
        Offset(18, 24),
        Offset(42, 20),
        Offset(66, 52),
        Offset(82, 76),
        Offset(72, 84),
        Offset(50, 62),
        Offset(24, 42),
      ],
    ),
    _MapShape(
      name: 'Jawa',
      mapLabel: 'Jawa',
      labelPosition: Offset(108, 115),
      points: [
        Offset(86, 92),
        Offset(145, 94),
        Offset(148, 104),
        Offset(88, 103),
      ],
    ),
    _MapShape(
      name: 'Bali & NTB',
      points: [
        Offset(151, 101),
        Offset(173, 103),
        Offset(174, 108),
        Offset(151, 106),
      ],
    ),
    _MapShape(
      name: 'NTT',
      points: [
        Offset(179, 105),
        Offset(215, 111),
        Offset(213, 116),
        Offset(179, 111),
      ],
    ),
    _MapShape(
      name: 'Kalimantan',
      points: [
        Offset(127, 38),
        Offset(162, 32),
        Offset(177, 51),
        Offset(169, 79),
        Offset(146, 83),
        Offset(131, 62),
      ],
    ),
    _MapShape(
      name: 'Sulawesi',
      points: [
        Offset(190, 43),
        Offset(205, 35),
        Offset(212, 44),
        Offset(205, 54),
        Offset(222, 56),
        Offset(215, 65),
        Offset(203, 61),
        Offset(197, 78),
        Offset(191, 67),
        Offset(197, 54),
      ],
    ),
    _MapShape(
      name: 'Maluku Utara',
      mapLabel: 'Maluku Utara',
      labelPosition: Offset(222, 26),
      points: [
        Offset(224, 44),
        Offset(230, 41),
        Offset(233, 48),
        Offset(229, 53),
        Offset(223, 51),
      ],
    ),
    _MapShape(
      name: 'Papua',
      mapLabel: 'Papua',
      labelPosition: Offset(280, 105),
      points: [
        Offset(250, 64),
        Offset(273, 58),
        Offset(294, 62),
        Offset(317, 68),
        Offset(315, 83),
        Offset(295, 88),
        Offset(278, 82),
        Offset(258, 85),
      ],
    ),
  ];

  static bool _containsPoint(List<Offset> polygon, Offset point) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i];
      final b = polygon[j];
      final crosses = (a.dy > point.dy) != (b.dy > point.dy);
      if (crosses &&
          point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }
}

class _MapShape {
  const _MapShape({
    required this.name,
    required this.points,
    this.mapLabel,
    this.labelPosition,
  });

  final String name;
  final List<Offset> points;
  final String? mapLabel;
  final Offset? labelPosition;
}

class _IndonesiaRatingPainter extends CustomPainter {
  const _IndonesiaRatingPainter({
    required this.regions,
    required this.selectedRegion,
  });

  final List<_MapRegionSummary> regions;
  final String? selectedRegion;

  static Color _ratingColor(double? rating) {
    if (rating == null) return const Color(0xFFC9D2CF);
    if (rating >= 4.3) return const Color(0xFF168277);
    if (rating >= 4.0) return const Color(0xFFEEA344);
    return const Color(0xFFD96A75);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 340, size.height / 130);
    for (final shape in _IndonesiaRatingMap._mapShapes) {
      final region = regions
          .where((item) => item.name == shape.name)
          .firstOrNull;
      final path = Path()..addPolygon(shape.points, true);
      canvas.drawPath(
        path,
        Paint()
          ..color = _ratingColor(region?.averageRating)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = selectedRegion == shape.name ? AppColors.teal : Colors.white
          ..strokeWidth = selectedRegion == shape.name ? 2 : 1.2
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      if (shape.mapLabel case final label?) {
        final rating = region?.averageRating?.toStringAsFixed(1) ?? '—';
        final text = TextPainter(
          text: TextSpan(
            text: '$label $rating',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 82);
        text.paint(canvas, shape.labelPosition!);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IndonesiaRatingPainter oldDelegate) =>
      oldDelegate.regions != regions ||
      oldDelegate.selectedRegion != selectedRegion;
}

String _formatRupiah(double? value) {
  if (value == null) return '—';
  final amount = value.round().toString();
  return 'Rp${amount.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: p.muted),
        ),
      ],
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: TextStyle(fontSize: 10, color: p.muted),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value / 5,
                minHeight: 8,
                color: color,
                backgroundColor: p.line,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            value.toStringAsFixed(1),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _Review {
  const _Review(
    this.initials,
    this.rating,
    this.route,
    this.comment,
    this.sentiment,
  );

  final String initials;
  final String rating;
  final String route;
  final String comment;
  final String sentiment;
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final _Review review;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final positive = review.sentiment == 'Positif';
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: positive
                    ? p.mint
                    : (p.isDark
                          ? const Color(0xFF3E2626)
                          : const Color(0xFFFFECE8)),
                child: Text(
                  review.initials,
                  style: TextStyle(
                    fontSize: 9,
                    color: positive ? p.teal : p.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${review.rating} ★  ${review.route}',
                  style: TextStyle(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                review.sentiment,
                style: TextStyle(
                  color: positive ? p.teal : p.red,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review.comment,
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: p.muted,
            ),
          ),
        ],
      ),
    );
  }
}
