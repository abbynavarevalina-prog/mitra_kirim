import 'package:flutter/material.dart';

import 'app_theme.dart';

class KalkulatorPage extends StatefulWidget {
  const KalkulatorPage({super.key});

  @override
  State<KalkulatorPage> createState() => _KalkulatorPageState();
}

class _KalkulatorPageState extends State<KalkulatorPage> {
  static const _provinces = [
    'Jawa Tengah',
    'Jawa Barat',
    'DKI Jakarta',
    'Jawa Timur',
    'Bali',
    'Maluku Utara',
  ];
  static const _couriers = ['J&T Express', 'SiCepat', 'JNE', 'Pos Indonesia'];
  final _weightController = TextEditingController(text: '1');
  String _origin = _provinces.first;
  String _destination = _provinces[5];
  String _category = 'Pakaian';
  bool _calculated = true;
  int _weight = 1;
  double _subsidy = 10000;
  String _selectedCourier = 'J&T Express';

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  void _calculate() {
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
    });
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
            for (final item in [
              'Pakaian',
              'Kuliner',
              'Kerajinan',
              'Elektronik',
            ])
              ChoiceChip(
                label: Text(item),
                selected: item == _category,
                onSelected: (_) => setState(() => _category = item),
                selectedColor: AppColors.mint,
                labelStyle: TextStyle(
                  color: item == _category ? AppColors.teal : AppColors.muted,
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
              const Row(
                children: [
                  Icon(Icons.route_outlined, color: AppColors.teal, size: 19),
                  SizedBox(width: 8),
                  Text(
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
                      (value) => setState(() => _origin = value!),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 18, left: 7, right: 7),
                    child: Icon(
                      Icons.arrow_forward,
                      color: AppColors.teal,
                      size: 18,
                    ),
                  ),
                  Expanded(
                    child: _dropdown(
                      'Provinsi Tujuan',
                      _destination,
                      _provinces,
                      (value) => setState(() => _destination = value!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              _dropdown('Kategori Produk', _category, const [
                'Pakaian',
                'Makanan & Minuman',
                'Kerajinan',
                'Elektronik',
              ], (value) => setState(() => _category = value!)),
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
                const SectionTitle(
                  'Hasil Analisis Rute',
                  trailing: _StatusPill(
                    label: 'Risiko rendah',
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Ongkir',
                        value: _rupiah(_priceFor(0)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Durasi',
                        value: '5–7 hari',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: AppColors.orange,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tarif merupakan estimasi. Harga akhir dapat berubah mengikuti kebijakan kurir.',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: AppColors.muted,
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
                for (var i = 0; i < _couriers.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _CourierRow(
                      name: _couriers[i],
                      price: _rupiah(_priceFor(i)),
                      selected: _couriers[i] == _selectedCourier,
                      duration: i == 2 ? '4–6 hari' : '5–7 hari',
                      onTap: () =>
                          setState(() => _selectedCourier = _couriers[i]),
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
                const SectionTitle(
                  'Simulasi What-If',
                  trailing: Icon(Icons.tune, color: AppColors.teal, size: 19),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Geser untuk melihat dampak subsidi terhadap margin.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                Slider(
                  value: _subsidy,
                  min: 0,
                  max: 25000,
                  divisions: 10,
                  label: _rupiah(_subsidy.round()),
                  onChanged: (value) => setState(() => _subsidy = value),
                  activeColor: AppColors.teal,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rp0',
                      style: TextStyle(color: AppColors.muted, fontSize: 10),
                    ),
                    Text(
                      'Subsidi ongkir   ${_rupiah(_subsidy.round())}',
                      style: const TextStyle(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                    const Text(
                      'Rp25.000',
                      style: TextStyle(color: AppColors.muted, fontSize: 10),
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
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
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

class _CourierRow extends StatelessWidget {
  const _CourierRow({
    required this.name,
    required this.price,
    required this.duration,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String price;
  final String duration;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                ? AppColors.mint.withValues(alpha: .65)
                : AppColors.cream,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: selected ? AppColors.teal : AppColors.orange,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Estimasi $duration',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price,
                style: const TextStyle(
                  color: AppColors.teal,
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
