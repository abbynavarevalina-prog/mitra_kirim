import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'dataset_service.dart';
import 'merchant_data.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  bool _churnNotifications = true;
  bool _highRiskMode = false;
  late Future<DatasetSummary> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = DatasetSummary.forMerchant(MerchantData.profile.value);
    MerchantData.profile.addListener(_onProfileChanged);
  }

  @override
  void dispose() {
    MerchantData.profile.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onProfileChanged() {
    setState(() {
      _summaryFuture = DatasetSummary.forMerchant(MerchantData.profile.value);
    });
  }

  Future<void> _logout() async {
    try {
      await ApiService.logout();
      await MerchantData.deactivateAccount();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal keluar dari akun: $error')));
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MerchantProfile>(
      valueListenable: MerchantData.profile,
      builder: (context, profile, _) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
        children: [
          const PageHeading(
            title: 'Profil & Tentang',
            subtitle: 'Kelola profil dan preferensi Mitra Kirim.',
          ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [AppColors.teal, AppColors.darkTeal],
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.storefront,
                    color: AppColors.teal,
                    size: 27,
                  ),
                ),
                SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.shopName.isEmpty
                            ? profile.greetingName
                            : profile.shopName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${profile.province.isEmpty ? 'Provinsi belum diatur' : profile.province} • ${profile.category.isEmpty ? 'Kategori belum diatur' : profile.category}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        profile.fullName.isNotEmpty
                            ? 'Pemilik: ${profile.fullName}'
                            : 'Akun: ${profile.email.isEmpty ? 'belum tersedia' : profile.email}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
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
                const SectionTitle(
                  'Informasi Dataset',
                  trailing: _InfoPill('CSV transaksi'),
                ),
                const SizedBox(height: 9),
                FutureBuilder<DatasetSummary>(
                  future: _summaryFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text(
                        'Dataset belum terhubung. Jalankan backend untuk melihat jumlah transaksi yang sesuai dengan toko.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.muted,
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    return Text(
                      '${snapshot.data!.totalTransactions} transaksi untuk kategori ${profile.category.isEmpty ? 'belum diatur' : profile.category} dengan provinsi asal ${profile.province.isEmpty ? 'belum diatur' : profile.province}.',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.ink,
                      ),
                    );
                  },
                ),
                const Divider(height: 20),
                const _InfoRow(label: 'Sumber', value: 'data/transaksi.csv'),
                const SizedBox(height: 7),
                const _InfoRow(
                  label: 'Filter',
                  value: 'Kategori + provinsi asal',
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          ValueListenableBuilder<List<SavedSimulation>>(
            valueListenable: MerchantData.simulations,
            builder: (context, simulations, _) => AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    'Simulasi Tersimpan',
                    trailing: _InfoPill('${simulations.length} riwayat'),
                  ),
                  const SizedBox(height: 9),
                  if (simulations.isEmpty)
                    const Text(
                      'Belum ada riwayat. Simpan hasil dari Cek Kurir Terbaik atau Hitung Risiko untuk melihatnya di sini.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    )
                  else
                    for (
                      var index = 0;
                      index < simulations.length;
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(height: 8),
                      _SimulationRow(
                        simulation: simulations[index],
                        onTap: () =>
                            _showSimulation(context, simulations[index]),
                      ),
                    ],
                ],
              ),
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
                  child: Text(
                    'Pengaturan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    value: _churnNotifications,
                    onChanged: (value) =>
                        setState(() => _churnNotifications = value),
                    activeThumbColor: AppColors.teal,
                    title: const Text(
                      'Notifikasi Risiko Churn',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Peringatan saat pelanggan mulai tidak aktif.',
                      style: TextStyle(fontSize: 10),
                    ),
                    dense: true,
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile(
                    value: _highRiskMode,
                    onChanged: (value) => setState(() => _highRiskMode = value),
                    activeThumbColor: AppColors.teal,
                    title: const Text(
                      'Mode Kontras Tinggi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Perjelas warna indikator risiko.',
                      style: TextStyle(fontSize: 10),
                    ),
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
              children: const [
                Text(
                  'Pendamping pengiriman dan pengelolaan ongkir untuk UMKM Indonesia.',
                ),
              ],
            ),
            icon: const Icon(Icons.info_outline),
            label: const Text('Tentang Mitra Kirim'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.teal,
              side: const BorderSide(color: AppColors.line),
            ),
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
      ),
    );
  }

  void _showSimulation(BuildContext context, SavedSimulation simulation) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(simulation.title),
        content: Text(
          'Kategori: ${simulation.category}\n'
          'Rute: ${simulation.origin} → ${simulation.destination}\n'
          'Kurir: ${simulation.courier}\n'
          'Estimasi ongkir: Rp${simulation.price}\n'
          'Durasi: ${simulation.duration}\n'
          '${simulation.detail}\n'
          'Waktu: ${simulation.createdAt.toLocal()}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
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
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.teal,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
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
        SizedBox(
          width: 85,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SimulationRow extends StatelessWidget {
  const _SimulationRow({required this.simulation, required this.onTap});

  final SavedSimulation simulation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                color: AppColors.teal,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${simulation.origin} → ${simulation.destination}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${simulation.title} • ${simulation.category}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
