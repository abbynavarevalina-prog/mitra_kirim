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
      final reviewsRes = await ApiService.reviews({
        ...?_query,
        'limit': '5',
      });
      if (!mounted) return;

      if (chartsRes.statusCode != 200) {
        setState(() {
          _loading = false;
          _error = 'Data grafik tidak dapat dimuat (HTTP ${chartsRes.statusCode}).';
        });
        return;
      }

      final chartsBody = jsonDecode(chartsRes.body);
      final reviewsBody = reviewsRes.statusCode == 200
          ? jsonDecode(reviewsRes.body)
          : <dynamic>[];

      setState(() {
        _charts = chartsBody is Map<String, dynamic> ? chartsBody : null;
        _reviews = reviewsBody is List
            ? reviewsBody.whereType<Map<String, dynamic>>().toList()
            : const [];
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
  List<({String label, double value, Color color})> _durasiRating(
    Color primary,
  ) {
    final buckets = [
      (label: '1–3 hari', max: 3.0, color: primary),
      (label: '3–5 hari', max: 5.0, color: primary),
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

  List<({String label, double percent, Color color})> _churnLegend(
    Color primary,
  ) {
    final dist = _dist('per_risiko_churn');
    final total = dist.values.fold<num>(0, (sum, v) => sum + v);
    if (total == 0) return const [];
    Color colorFor(String key) => switch (key) {
      'Rendah' || 'Low' => primary,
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
    final total = _charts?['total'];
    final durasiRating = _durasiRating(context.themePrimary);
    final churnLegend = _churnLegend(context.themePrimary);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(
          title: 'Eksplor Data',
          subtitle: 'Pola pengiriman, rating provinsi, dan ulasan pelanggan UMKM.',
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '📊  Wawasan Nusantara',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.themeMint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Live 2026',
                      style: TextStyle(
                        color: context.themePrimary,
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
                style: TextStyle(color: context.themeMuted, fontSize: 12),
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
                      value: _loading || total is! num
                          ? '…'
                          : total.toString(),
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
              selectedColor: context.themePrimary,
              labelStyle: TextStyle(
                fontSize: 10,
                color: _kategori == null
                    ? (context.isDarkTheme
                          ? AppColors.darkBackground
                          : Colors.white)
                    : context.themeMuted,
              ),
              side: BorderSide.none,
            ),
            for (final item in DatasetCatalog.categories)
              ChoiceChip(
                label: Text(item, style: const TextStyle(fontSize: 10)),
                selected: _kategori == item,
                onSelected: (_) {
                  setState(() => _kategori = item);
                  _load();
                },
                selectedColor: context.themePrimary,
                labelStyle: TextStyle(
                  fontSize: 10,
                  color: _kategori == item
                      ? (context.isDarkTheme
                            ? AppColors.darkBackground
                            : Colors.white)
                      : context.themeMuted,
                ),
                side: BorderSide.none,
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
              style: TextStyle(color: context.themeMuted, fontSize: 12),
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
                  trailing: Icon(
                    Icons.query_stats,
                    color: context.themePrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rating rata-rata per bucket lama kirim',
                  style: TextStyle(color: context.themeMuted, fontSize: 11),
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
                const SectionTitle(
                  'Distribusi Risiko Churn',
                  trailing: Icon(Icons.pie_chart_outline, color: AppColors.red),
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
                              backgroundColor: AppColors.red.withValues(
                                alpha: .75,
                              ),
                              color: AppColors.orange,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(_churnHighShare * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Risiko',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: context.themeMuted,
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
                  trailing: Icon(Icons.map_outlined, color: context.themePrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Klik provinsi untuk melihat detail rating.',
                  style: TextStyle(color: context.themeMuted, fontSize: 11),
                ),
                const SizedBox(height: 13),
                Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: context.themeSubtle,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.public,
                          size: 54,
                          color: context.themePrimary,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final entry in _dist('per_platform').entries)
                              Text(
                                '${entry.key}: ${entry.value}',
                                style: const TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SectionTitle('Ulasan Terbaru'),
          const SizedBox(height: 8),
          if (_reviews.isEmpty)
            Text(
              'Belum ada ulasan untuk filter ini.',
              style: TextStyle(color: context.themeMuted, fontSize: 12),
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
              foregroundColor: context.themePrimary,
              side: BorderSide(color: context.themePrimary),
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

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: context.themeText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: context.themeMuted),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: TextStyle(fontSize: 10, color: context.themeMuted),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value / 5,
                minHeight: 8,
                color: color,
                backgroundColor: context.themeLine,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            value.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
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
                    ? context.themeMint
                    : (context.isDarkTheme
                          ? AppColors.red.withValues(alpha: .14)
                          : const Color(0xFFFFECE8)),
                child: Text(
                  review.initials,
                  style: TextStyle(
                    fontSize: 9,
                    color: context.themePrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${review.rating} ★  ${review.route}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                review.sentiment,
                style: TextStyle(
                  color: positive ? context.themePrimary : AppColors.red,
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
              color: context.themeMuted,
            ),
          ),
        ],
      ),
    );
  }
}
