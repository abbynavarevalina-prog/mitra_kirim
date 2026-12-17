import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'kurir.dart';

class BerandaPage extends StatelessWidget {
  const BerandaPage({super.key, required this.onOpenCalculator});

  final VoidCallback onOpenCalculator;

  Future<void> _openCouriers(BuildContext context) async {
    final selectedCourier = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const KurirPage()));
    if (!context.mounted || selectedCourier == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$selectedCourier dipilih sebagai kurir.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.mint,
              child: Icon(Icons.storefront, color: AppColors.teal),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mitra Kirim',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    'Pendamping UMKM',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _openCouriers(context),
              icon: const Icon(Icons.wb_sunny_outlined, size: 16),
              label: const Text('Jawa Tengah'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.teal,
                side: const BorderSide(color: AppColors.line),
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
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, Mitra UMKM',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    SizedBox(height: 5),
                    Text(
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
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: Colors.white,
                  size: 29,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Total Transaksi',
                value: '1.000',
                detail: '+12,4% bulan ini',
                icon: Icons.receipt_long,
                color: AppColors.teal,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Rating Rata-rata',
                value: '4,7 / 5,0',
                detail: 'Dari 320 ulasan',
                icon: Icons.star_outline,
                color: AppColors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Repeat Order',
                value: '38,6%',
                detail: '+5,2% vs Mei',
                icon: Icons.autorenew,
                color: AppColors.teal,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Risiko Tinggi',
                value: '21,4%',
                detail: '214 transaksi rentan',
                icon: Icons.favorite_border,
                color: AppColors.red,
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
              const Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: AppColors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Insight Hari Ini',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  _Tag('Perlu Aksi', color: AppColors.orange),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Rute Jawa Tengah → Maluku Utara meningkat. Periksa ongkir agar margin tetap terjaga.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.ink,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {},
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
          onPressed: onOpenCalculator,
          icon: Icons.calculate_outlined,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _openCouriers(context),
          icon: const Icon(Icons.local_shipping_outlined, size: 18),
          label: const Text('Cek Kurir Terbaik'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.teal,
            side: const BorderSide(color: AppColors.line),
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
        const SizedBox(height: 18),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                'Tren Repeat Order 6 Bulan',
                trailing: _Tag('+7,4%', color: AppColors.teal),
              ),
              const SizedBox(height: 6),
              const Text(
                'Jan – Jun 2026  •  naik konsisten',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 85,
                child: CustomPaint(
                  painter: _TrendPainter(),
                  child: const Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 0),
                      child: Text(
                        'Jan      Feb      Mar      Apr      Mei      Jun',
                        style: TextStyle(fontSize: 10, color: AppColors.muted),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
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
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ),
              Icon(icon, size: 17, color: color),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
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

class _TrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      Offset(0, size.height * .69),
      Offset(size.width * .18, size.height * .56),
      Offset(size.width * .38, size.height * .62),
      Offset(size.width * .57, size.height * .35),
      Offset(size.width * .78, size.height * .28),
      Offset(size.width, size.height * .08),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.teal
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3.2, Paint()..color = AppColors.teal);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
