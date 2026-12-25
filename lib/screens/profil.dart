import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/screens/licenses_page.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/services/dataset_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  bool _churnNotifications = true;
  bool _highRiskMode = false;
  bool _showAllSimulations = false;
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
                GestureDetector(
                  onTap: () => _showPhotoMenu(profile),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _ProfileAvatar(profile: profile),
                      Positioned(
                        right: -3,
                        bottom: -3,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.mint,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: AppColors.teal,
                            size: 14,
                          ),
                        ),
                      ),
                    ],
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
                      return Text(
                        'Dataset belum terhubung. Jalankan backend untuk melihat jumlah transaksi yang sesuai dengan toko.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: context.palette.muted,
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    return Text(
                      '${snapshot.data!.totalTransactions} transaksi untuk kategori ${profile.category.isEmpty ? 'belum diatur' : profile.category} dengan provinsi asal ${profile.province.isEmpty ? 'belum diatur' : profile.province}.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: context.palette.ink,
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
                    Text(
                      'Belum ada riwayat. Simpan hasil dari Cek Kurir Terbaik atau Hitung Risiko untuk melihatnya di sini.',
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    )
                  else ...[
                    for (
                      var index = 0;
                      index <
                          (_showAllSimulations
                              ? simulations.length
                              : simulations.length.clamp(0, 5));
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(height: 8),
                      _SimulationRow(
                        simulation: simulations[index],
                        onTap: () =>
                            _showSimulation(context, simulations[index]),
                      ),
                    ],
                    if (simulations.length > 5) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: () => setState(
                            () => _showAllSimulations = !_showAllSimulations,
                          ),
                          icon: Icon(
                            _showAllSimulations
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                          label: Text(
                            _showAllSimulations
                                ? 'Tampilkan lebih sedikit'
                                : 'Tampilkan semua riwayat (${simulations.length})',
                          ),
                        ),
                      ),
                    ],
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
                    activeThumbColor: context.palette.teal,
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
                    activeThumbColor: context.palette.teal,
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
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Mitra Kirim'),
                content: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 460,
                    maxHeight: MediaQuery.sizeOf(context).height * .62,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Versi 1.0.0',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Mitra Kirim adalah aplikasi web pendamping UMKM '
                          'untuk membantu merencanakan pengiriman, memahami '
                          'biaya, dan memantau performa toko.',
                          style: TextStyle(fontSize: 13, height: 1.45),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Fitur utama',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const _AboutFeature(
                          icon: Icons.local_shipping_outlined,
                          title: 'Cek kurir dan ongkir',
                          description:
                              'Bandingkan pilihan layanan kurir berdasarkan '
                              'rute dan informasi pengiriman yang tersedia.',
                        ),
                        const _AboutFeature(
                          icon: Icons.calculate_outlined,
                          title: 'Kalkulator pengiriman',
                          description:
                              'Simulasikan biaya, nilai barang, subsidi ongkir, '
                              'dan indikator risiko sebelum menentukan strategi.',
                        ),
                        const _AboutFeature(
                          icon: Icons.bar_chart_outlined,
                          title: 'Eksplorasi data',
                          description:
                              'Lihat ringkasan transaksi, rating wilayah, '
                              'pola pengiriman, dan ulasan pelanggan.',
                        ),
                        const _AboutFeature(
                          icon: Icons.auto_awesome_outlined,
                          title: 'Asisten Mitra Kirim',
                          description:
                              'Ajukan pertanyaan seputar ongkir, kurir, dan '
                              'pengembangan usaha melalui chat.',
                        ),
                        const _AboutFeature(
                          icon: Icons.history_outlined,
                          title: 'Profil dan riwayat',
                          description:
                              'Kelola informasi toko serta buka kembali '
                              'simulasi pengiriman yang tersimpan.',
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Data dan saran mengikuti informasi yang tersedia '
                          'saat layanan terhubung. Ongkir akhir dapat berbeda '
                          'sesuai layanan kurir dan kondisi pengiriman.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LicensesPage(),
                        ),
                      );
                    },
                    child: const Text('Lihat lisensi'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.info_outline),
            label: const Text('Tentang Mitra Kirim'),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.palette.teal,
              side: BorderSide(color: context.palette.line),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Keluar dari Akun'),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.palette.red,
              side: BorderSide(
                color: context.palette.red.withValues(alpha: .35),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickPhoto(MerchantProfile profile, ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 88,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    await MerchantData.updateProfile(
      profile.copyWith(photoBase64: base64Encode(bytes), avatarKey: ''),
    );
  }

  void _showPhotoMenu(MerchantProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            decoration: BoxDecoration(
              color: sheetContext.palette.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ganti Foto Profil',
                          style: TextStyle(
                            color: sheetContext.palette.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PhotoMenuTile(
                    icon: Icons.photo_library_outlined,
                    iconColor: const Color(0xFF4B87C5),
                    backgroundColor: const Color(0xFFDDEAFF),
                    title: 'Ganti Foto dari Galeri',
                    subtitle: 'Pilih foto toko dari perangkat',
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await _pickPhoto(profile, ImageSource.gallery);
                    },
                  ),
                  const SizedBox(height: 9),
                  _PhotoMenuTile(
                    icon: Icons.camera_alt_outlined,
                    iconColor: const Color(0xFF15805D),
                    backgroundColor: const Color(0xFFDDF3E8),
                    title: 'Ambil dari Kamera',
                    subtitle: 'Foto langsung dengan kamera',
                    onTap: () async {
                      Navigator.pop(sheetContext);
                      await _pickPhoto(profile, ImageSource.camera);
                    },
                  ),
                  const SizedBox(height: 9),
                  _PhotoMenuTile(
                    icon: Icons.tune,
                    iconColor: const Color(0xFFE68A22),
                    backgroundColor: const Color(0xFFFFEDD4),
                    title: 'Atur Ukuran & Posisi Foto',
                    subtitle: 'Perbesar, perkecil, atau sesuaikan ukuran',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showPhotoAdjust(profile);
                    },
                  ),
                  if (profile.photoBase64.isNotEmpty ||
                      profile.avatarKey.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    _PhotoMenuTile(
                      icon: Icons.delete_outline,
                      iconColor: const Color(0xFFC84A4A),
                      backgroundColor: const Color(0xFFFFDCDC),
                      title: 'Hapus Foto Profil',
                      subtitle: 'Kembalikan ke ikon toko',
                      onTap: () async {
                        Navigator.pop(sheetContext);
                        await MerchantData.updateProfile(
                          profile.copyWith(photoBase64: '', avatarKey: ''),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'Atau pilih ikon avatar:',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final key in [
                        'pink',
                        'purple',
                        'blue',
                        'green',
                        'orange',
                      ])
                        GestureDetector(
                          onTap: () async {
                            Navigator.pop(sheetContext);
                            await MerchantData.updateProfile(
                              profile.copyWith(photoBase64: '', avatarKey: key),
                            );
                          },
                          child: _AvatarChoice(avatarKey: key),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPhotoAdjust(MerchantProfile profile) {
    var size = profile.photoSize;
    var scale = profile.photoScale;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Atur Ukuran Foto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileAvatar(
                profile: profile.copyWith(photoSize: size, photoScale: scale),
              ),
              const SizedBox(height: 18),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Ukuran lingkaran'),
              ),
              Slider(
                value: size,
                min: 44,
                max: 72,
                divisions: 28,
                label: '${size.round()}',
                onChanged: (value) => setDialogState(() => size = value),
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Skala foto'),
              ),
              Slider(
                value: scale,
                min: 0.8,
                max: 1.8,
                divisions: 10,
                label: '${scale.toStringAsFixed(1)}x',
                onChanged: (value) => setDialogState(() => scale = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await MerchantData.updateProfile(
                  profile.copyWith(photoSize: size, photoScale: scale),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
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

class _AboutFeature extends StatelessWidget {
  const _AboutFeature({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.mint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: p.teal, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: p.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.profile});

  final MerchantProfile profile;

  @override
  Widget build(BuildContext context) {
    final size = profile.photoSize;
    Widget child;
    if (profile.photoBase64.isNotEmpty) {
      child = ClipOval(
        child: Transform.scale(
          scale: profile.photoScale,
          child: Image.memory(
            base64Decode(profile.photoBase64),
            fit: BoxFit.cover,
            width: size,
            height: size,
          ),
        ),
      );
    } else if (profile.avatarKey.isNotEmpty) {
      final color = _avatarColor(profile.avatarKey);
      child = CircleAvatar(
        radius: size / 2,
        backgroundColor: color.withValues(alpha: .16),
        child: Icon(
          Icons.face_retouching_natural,
          color: color,
          size: size * .52,
        ),
      );
    } else {
      child = CircleAvatar(
        radius: size / 2,
        backgroundColor: Colors.white,
        child: Icon(Icons.storefront, color: AppColors.teal, size: size * .52),
      );
    }
    return SizedBox(width: size, height: size, child: child);
  }

  static Color _avatarColor(String key) {
    return switch (key) {
      'pink' => const Color(0xFFE94A91),
      'purple' => const Color(0xFF8A4FC7),
      'blue' => const Color(0xFF4A96D8),
      'green' => const Color(0xFF50A858),
      'orange' => const Color(0xFFE58A22),
      _ => AppColors.teal,
    };
  }
}

class _AvatarChoice extends StatelessWidget {
  const _AvatarChoice({required this.avatarKey});

  final String avatarKey;

  @override
  Widget build(BuildContext context) {
    final color = _ProfileAvatar._avatarColor(avatarKey);
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.face_retouching_natural, color: color, size: 34),
    );
  }
}

class _PhotoMenuTile extends StatelessWidget {
  const _PhotoMenuTile({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: p.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: p.teal,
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
    final p = context.palette;
    return Row(
      children: [
        SizedBox(
          width: 85,
          child: Text(
            label,
            style: TextStyle(color: p.muted, fontSize: 10),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: p.ink,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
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
    final p = context.palette;
    return Material(
      color: p.surfaceSubtle,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: p.teal,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${simulation.origin} → ${simulation.destination}',
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${simulation.title} • ${simulation.category}',
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}
