import 'package:flutter/material.dart';

import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/screens/kurir.dart';
import 'package:mitra_kirim/services/dataset_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';
import 'package:mitra_kirim/widgets/brand_logo.dart';

class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key, required this.onOpenCalculator});

  final VoidCallback onOpenCalculator;

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  DatasetSummary? _summary;
  bool _isLoading = true;
  bool _hasLoadError = false;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    MerchantData.profile.addListener(_onProfileChanged);
    _loadSummary(MerchantData.profile.value);
  }

  @override
  void dispose() {
    MerchantData.profile.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onProfileChanged() => _loadSummary(MerchantData.profile.value);

  Future<void> _openCouriers(BuildContext context) async {
    final selectedCourier = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => KurirPage(
          initialOrigin: MerchantData.profile.value.province,
          category: MerchantData.profile.value.category,
        ),
      ),
    );
    if (!context.mounted || selectedCourier == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Simulasi $selectedCourier tersimpan di Profil.')),
    );
  }

  Future<void> _loadSummary(MerchantProfile profile) async {
    final version = ++_loadVersion;
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasLoadError = false;
        _summary = null;
      });
    }
    try {
      final summary = await DatasetSummary.forMerchant(profile);
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on Exception {
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _hasLoadError = true;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ValueListenableBuilder<MerchantProfile>(
      valueListenable: MerchantData.profile,
      builder: (context, profile, _) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        children: [
          Row(
            children: [
              BrandLogo(
                size: 40,
                fallbackIcon: Icons.storefront,
                fallbackColor: p.teal,
                backgroundColor: p.mint,
                shape: BoxShape.circle,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.greetingName,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      profile.province.isEmpty
                          ? 'Pendamping UMKM'
                          : profile.province,
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: ThemeController.toggle,
                icon: Icon(
                  ThemeController.isDark.value
                      ? Icons.nightlight_round
                      : Icons.wb_sunny_outlined,
                  size: 16,
                ),
                label: Text(
                  ThemeController.isDark.value ? 'Tema Gelap' : 'Tema Terang',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.teal,
                  backgroundColor: p.surface,
                  side: BorderSide(color: p.line),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [AppColors.teal, AppColors.darkTeal],
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${profile.greetingName}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Selamat datang di Mitra Kirim',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Pantau ongkir &\nkelola pesananmu hari ini.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                BrandLogo(
                  size: 58,
                  fallbackIcon: Icons.inventory_2_outlined,
                  fallbackColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Total Transaksi',
                  value: _isLoading
                      ? '…'
                      : _hasLoadError
                      ? '—'
                      : '${_summary?.totalTransactions ?? 0}',
                  detail: _hasLoadError
                      ? 'Dataset belum terhubung'
                      : '${profile.category.isEmpty ? 'Pilih kategori' : profile.category} • ${profile.province.isEmpty ? 'Pilih provinsi' : profile.province}',
                  icon: Icons.receipt_long,
                  color: p.teal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Rating Rata-rata',
                  value: _ratingLabel,
                  detail: 'Rata-rata dataset terfilter',
                  icon: Icons.star_outline,
                  color: p.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  label: 'Repeat Order',
                  value: _percentLabel(_summary?.repeatOrderPercent),
                  detail: 'Transaksi repeat order',
                  icon: Icons.autorenew,
                  color: p.teal,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  label: 'Risiko Tinggi',
                  value: _percentLabel(_summary?.highRiskPercent),
                  detail: _hasLoadError
                      ? 'Dataset belum terhubung'
                      : '${_summary?.highRiskTransactions ?? 0} transaksi berisiko tinggi',
                  icon: Icons.favorite_border,
                  color: p.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: p.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Insight Hari Ini',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                        ),
                      ),
                    ),
                    _Tag('Perlu Aksi', color: p.orange),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _hasLoadError
                      ? 'Hubungkan backend dataset untuk melihat ringkasan transaksi toko.'
                      : 'Ringkasan transaksi kategori ${profile.category.isEmpty ? 'belum dipilih' : profile.category} dari provinsi ${profile.province.isEmpty ? 'belum dipilih' : profile.province}.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: p.ink,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: widget.onOpenCalculator,
                    icon: const Icon(Icons.arrow_forward, size: 15),
                    label: const Text('Lihat Saran'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          PrimaryButton(
            label: 'Hitung Ongkir & Risiko',
            onPressed: widget.onOpenCalculator,
            icon: Icons.calculate_outlined,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _openCouriers(context),
            icon: const Icon(Icons.local_shipping_outlined, size: 18),
            label: const Text('Cek Kurir Terbaik'),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.teal,
              side: BorderSide(color: p.line),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Filter Data Aktif',
                  trailing: Icon(
                    Icons.filter_alt_outlined,
                    color: p.teal,
                    size: 19,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Kategori: ${profile.category.isEmpty ? 'Belum diatur' : profile.category}\nProvinsi asal: ${profile.province.isEmpty ? 'Belum diatur' : profile.province}',
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _ratingLabel {
    if (_isLoading) return '…';
    if (_hasLoadError) return '—';
    final rating = _summary?.averageRating;
    return rating == null ? '—' : '${rating.toStringAsFixed(1)} / 5,0';
  }

  String _percentLabel(double? value) {
    if (_isLoading) return '…';
    if (_hasLoadError) return '—';
    return value == null ? '—' : '${value.toStringAsFixed(1)}%';
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ),
              Icon(icon, size: 17, color: color),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: TextStyle(
              color: p.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {required this.color});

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
