import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';

class EksporPage extends StatefulWidget {
  const EksporPage({super.key});

  @override
  State<EksporPage> createState() => _EksporPageState();
}

class _EksporPageState extends State<EksporPage> {
  String _period = 'Semua kategori';

  static const _reviews = [
    _Review('SK', '5.0', 'Batik Solo → Bandung', 'Paket sampai lebih cepat dari estimasi. Pelanggan puas dan pesan kembali.', 'Positif'),
    _Review('AH', '2.0', 'Kopi Temanggung → Jakarta', 'Ongkir mahal, paket terlambat dua hari. Kemasan perlu diperbaiki.', 'Negatif'),
  ];

  Future<void> _copyReport() async {
    const report = 'Mitra Kirim - Ringkasan Ekspor Data\nPeriode: Juni 2026\nTransaksi: 1.000\nProvinsi: 34\nKategori: 5\nTransaksi berhasil: 38,6%';
    await Clipboard.setData(const ClipboardData(text: report));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan laporan disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(title: 'Eksplor Data', subtitle: 'Pola pengiriman, rating provinsi, dan ulasan pelanggan UMKM.'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('📊  Wawasan Nusantara', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
                    child: const Text('Live 2026', style: TextStyle(color: AppColors.teal, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text('Data agregat pengiriman UMKM Indonesia', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 17),
              const Row(
                children: [
                  Expanded(child: _SummaryStat(value: '34', label: 'Provinsi')),
                  Expanded(child: _SummaryStat(value: '5', label: 'Kategori')),
                  Expanded(child: _SummaryStat(value: '1.000', label: 'Transaksi')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          children: [
            for (final period in ['Semua kategori', 'Kuliner', 'Fashion', 'Kerajinan'])
              ChoiceChip(
                label: Text(period),
                selected: _period == period,
                onSelected: (_) => setState(() => _period = period),
                selectedColor: AppColors.teal,
                labelStyle: TextStyle(fontSize: 10, color: _period == period ? Colors.white : AppColors.muted),
                side: BorderSide.none,
              ),
          ],
        ),
        const SizedBox(height: 13),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Durasi vs Rating', trailing: Icon(Icons.query_stats, color: AppColors.teal)),
              const SizedBox(height: 4),
              const Text('Rating berdasarkan lama kirim', style: TextStyle(color: AppColors.muted, fontSize: 11)),
              const SizedBox(height: 12),
              const _RatingBar(label: '1–3 hari', value: 4.8, color: AppColors.teal),
              const _RatingBar(label: '3–5 hari', value: 4.4, color: AppColors.teal),
              const _RatingBar(label: '5–7 hari', value: 4.1, color: AppColors.orange),
              const _RatingBar(label: '> 7 hari', value: 2.3, color: AppColors.red),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Distribusi Risiko Churn', trailing: Icon(Icons.pie_chart_outline, color: AppColors.red)),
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
                            value: .62,
                            strokeWidth: 13,
                            backgroundColor: AppColors.red.withValues(alpha: .75),
                            color: AppColors.orange,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('1.000', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            Text('UMKM', style: TextStyle(fontSize: 10, color: AppColors.muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Legend(color: AppColors.teal, label: 'Rendah 42%'),
                        SizedBox(height: 8),
                        _Legend(color: AppColors.orange, label: 'Sedang 38%'),
                        SizedBox(height: 8),
                        _Legend(color: AppColors.red, label: 'Tinggi 20%'),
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
              const SectionTitle('Peta Rating Provinsi', trailing: Icon(Icons.map_outlined, color: AppColors.teal)),
              const SizedBox(height: 4),
              const Text('Klik provinsi untuk melihat detail rating.', style: TextStyle(color: AppColors.muted, fontSize: 11)),
              const SizedBox(height: 13),
              Container(
                height: 130,
                width: double.infinity,
                decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(16)),
                child: const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.public, size: 54, color: AppColors.teal),
                      SizedBox(width: 12),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('4.2–4.8 Baik', style: TextStyle(fontSize: 11)),
                          Text('3.1–4.2 Sedang', style: TextStyle(fontSize: 11, color: AppColors.orange)),
                          Text('< 3.1 Perlu perhatian', style: TextStyle(fontSize: 11, color: AppColors.red)),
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
        for (final review in _reviews) ...[
          _ReviewCard(review: review),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: _copyReport,
          icon: const Icon(Icons.file_download_outlined),
          label: const Text('Salin Ringkasan Data'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.teal, side: const BorderSide(color: AppColors.teal)),
        ),
      ],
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
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
      ],
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 56, child: Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: value / 5, minHeight: 8, color: color, backgroundColor: AppColors.line),
            ),
          ),
          const SizedBox(width: 9),
          Text(value.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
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
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _Review {
  const _Review(this.initials, this.rating, this.route, this.comment, this.sentiment);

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
                backgroundColor: positive ? AppColors.mint : const Color(0xFFFFECE8),
                child: Text(review.initials, style: const TextStyle(fontSize: 9, color: AppColors.teal)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text('${review.rating} ★  ${review.route}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11))),
              Text(review.sentiment, style: TextStyle(color: positive ? AppColors.teal : AppColors.red, fontSize: 10)),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.comment, style: const TextStyle(fontSize: 11, height: 1.4, color: AppColors.muted)),
        ],
      ),
    );
  }
}
