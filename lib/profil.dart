import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_theme.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  bool _churnNotifications = true;
  bool _highRiskMode = false;

  Future<void> _logout() async {
    try {
      await ApiService.logout();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal keluar dari akun: $error')),
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(title: 'Profil & Tentang', subtitle: 'Kelola profil dan preferensi Mitra Kirim.'),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [AppColors.teal, AppColors.darkTeal]),
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: Colors.white,
                child: Icon(Icons.storefront, color: AppColors.teal, size: 27),
              ),
              SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Toko Batik Sekar Arum', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    SizedBox(height: 4),
                    Text('Jawa Tengah • Fashion & Batik', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(height: 8),
                    Text('4,7 ★   Rating     38,6% Repeat Order', style: TextStyle(color: Colors.white, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Informasi Dataset', trailing: _InfoPill('v2026.1')),
              const SizedBox(height: 9),
              const Text(
                '1.000 transaksi UMKM agregat di Indonesia 2026 dari 34 provinsi, 5 kategori, dan 13.500 rute.',
                style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.ink),
              ),
              const Divider(height: 20),
              const _InfoRow(label: 'Sumber', value: 'Riset Logistik UMKM Nusantara'),
              const SizedBox(height: 7),
              const _InfoRow(label: 'Pembaruan', value: 'Desember 2026'),
            ],
          ),
        ),
        const SizedBox(height: 13),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Simulasi Tersimpan', trailing: _InfoPill('3 baru')),
              const SizedBox(height: 9),
              const _SimulationRow(route: 'Jawa Tengah → Maluku Utara', detail: 'Batik • Subsidi Rp10.000', status: 'Perlu Subsidi', color: AppColors.orange),
              const SizedBox(height: 8),
              const _SimulationRow(route: 'Jawa Tengah → Papua', detail: 'Kopi • Subsidi Rp15.000', status: 'Risiko Tinggi', color: AppColors.red),
              const SizedBox(height: 8),
              const _SimulationRow(route: 'Jawa Tengah → Jawa Barat', detail: 'Kecantikan Herbal • Rp0', status: 'Aman', color: AppColors.teal),
            ],
          ),
        ),
        const SizedBox(height: 13),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(15, 15, 15, 4),
                child: Text('Pengaturan', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  value: _churnNotifications,
                  onChanged: (value) => setState(() => _churnNotifications = value),
                  activeThumbColor: AppColors.teal,
                  title: const Text('Notifikasi Risiko Churn', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Peringatan saat pelanggan mulai tidak aktif.', style: TextStyle(fontSize: 10)),
                  dense: true,
                ),
              ),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  value: _highRiskMode,
                  onChanged: (value) => setState(() => _highRiskMode = value),
                  activeThumbColor: AppColors.teal,
                  title: const Text('Mode Kontras Tinggi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Perjelas warna indikator risiko.', style: TextStyle(fontSize: 10)),
                  dense: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        OutlinedButton.icon(
          onPressed: () => showAboutDialog(
            context: context,
            applicationName: 'Mitra Kirim',
            applicationVersion: '1.0.0',
            children: const [Text('Pendamping pengiriman dan pengelolaan ongkir untuk UMKM Indonesia.')],
          ),
          icon: const Icon(Icons.info_outline),
          label: const Text('Tentang Mitra Kirim'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.teal, side: const BorderSide(color: AppColors.line)),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar dari Akun'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.red,
            side: BorderSide(color: AppColors.red.withValues(alpha: .35)),
          ),
        ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: const TextStyle(color: AppColors.teal, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 85, child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10))),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600))),
      ],
    );
  }
}

class _SimulationRow extends StatelessWidget {
  const _SimulationRow({required this.route, required this.detail, required this.status, required this.color});

  final String route;
  final String detail;
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.local_shipping_outlined, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(route, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(detail, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)),
              child: Text(status, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
