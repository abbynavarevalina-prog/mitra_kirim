import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'dataset_catalog.dart';
import 'merchant_data.dart';

class KurirPage extends StatefulWidget {
  const KurirPage({super.key, this.initialOrigin = '', this.category = ''});

  final String initialOrigin;
  final String category;

  @override
  State<KurirPage> createState() => _KurirPageState();
}

class _KurirPageState extends State<KurirPage> {
  static const _couriers = [
    _CourierOption(
      name: 'J&T Express',
      service: 'EZ',
      rating: '4,8',
      estimate: '5–7 hari',
      price: 'Rp19.800',
      description: 'Jangkauan luas dan cocok untuk pengiriman reguler.',
      icon: Icons.local_shipping_outlined,
      recommended: true,
    ),
    _CourierOption(
      name: 'SiCepat',
      service: 'REG',
      rating: '4,7',
      estimate: '4–6 hari',
      price: 'Rp22.500',
      description: 'Estimasi lebih cepat dengan pelacakan paket.',
      icon: Icons.bolt_outlined,
    ),
    _CourierOption(
      name: 'JNE',
      service: 'REG',
      rating: '4,6',
      estimate: '5–8 hari',
      price: 'Rp21.000',
      description: 'Pilihan layanan reguler dengan jaringan nasional.',
      icon: Icons.inventory_2_outlined,
    ),
    _CourierOption(
      name: 'Pos Indonesia',
      service: 'Paket Pos',
      rating: '4,5',
      estimate: '6–9 hari',
      price: 'Rp18.500',
      description: 'Alternatif hemat untuk paket non-urgent.',
      icon: Icons.markunread_mailbox_outlined,
    ),
  ];

  String _selectedCourier = 'J&T Express';
  String _origin = DatasetCatalog.sellerProvinces.first;
  String _destination = 'Maluku Utara';

  @override
  void initState() {
    super.initState();
    if (DatasetCatalog.sellerProvinces.contains(widget.initialOrigin)) {
      _origin = widget.initialOrigin;
    }
  }

  Future<void> _saveSelection() async {
    final courier = _couriers.firstWhere(
      (item) => item.name == _selectedCourier,
    );
    final price = int.parse(courier.price.replaceAll(RegExp(r'[^0-9]'), ''));
    try {
      await MerchantData.addSimulation(
        SavedSimulation(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: 'Cek Kurir Terbaik',
          category: widget.category.isEmpty
              ? MerchantData.profile.value.category
              : widget.category,
          origin: _origin,
          destination: _destination,
          courier: courier.name,
          price: price,
          duration: courier.estimate,
          detail: '${courier.service} • Rating ${courier.rating}/5.',
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.of(context).pop(_selectedCourier);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan simulasi: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pilihan Kurir',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
        children: [
          const PageHeading(
            title: 'Cek Kurir Terbaik',
            subtitle: 'Bandingkan estimasi ongkir dan pilih kurir untuk rute pengirimanmu.',
          ),
          AppCard(
            child: Column(
              children: [
                _provinceDropdown(
                  'Provinsi Asal',
                  _origin,
                  (value) => setState(() => _origin = value),
                ),
                const SizedBox(height: 12),
                _provinceDropdown(
                  'Provinsi Tujuan',
                  _destination,
                  (value) => setState(() => _destination = value),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kategori toko: ${widget.category.isEmpty ? 'Belum diatur' : widget.category}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          const SectionTitle('Kurir tersedia', trailing: _EstimateTag()),
          const SizedBox(height: 10),
          for (final courier in _couriers) ...[
            _CourierCard(
              courier: courier,
              selected: courier.name == _selectedCourier,
              onTap: () => setState(() => _selectedCourier = courier.name),
            ),
            const SizedBox(height: 10),
          ],
          const Padding(
            padding: EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
              'Tarif dan durasi merupakan estimasi, dapat berubah sesuai layanan dan kebijakan kurir.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        child: PrimaryButton(
          label: 'Pilih $_selectedCourier',
          icon: Icons.check_circle_outline,
          onPressed: _saveSelection,
        ),
      ),
    );
  }

  Widget _provinceDropdown(
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: DatasetCatalog.sellerProvinces
          .map(
            (province) => DropdownMenuItem(
              value: province,
              child: Text(province, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (province) {
        if (province != null) onChanged(province);
      },
    );
  }
}

class _CourierOption {
  const _CourierOption({
    required this.name,
    required this.service,
    required this.rating,
    required this.estimate,
    required this.price,
    required this.description,
    required this.icon,
    this.recommended = false,
  });

  final String name;
  final String service;
  final String rating;
  final String estimate;
  final String price;
  final String description;
  final IconData icon;
  final bool recommended;
}

class _CourierCard extends StatelessWidget {
  const _CourierCard({
    required this.courier,
    required this.selected,
    required this.onTap,
  });

  final _CourierOption courier;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.mint.withValues(alpha: .65) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.teal : AppColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : AppColors.cream,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(courier.icon, color: AppColors.teal),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                courier.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (courier.recommended) ...[
                              const SizedBox(width: 6),
                              const _RecommendedTag(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${courier.service}  •  ★ ${courier.rating}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? AppColors.teal : AppColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                courier.description,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.line),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppColors.teal,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    courier.estimate,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Estimasi ongkir',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    courier.price,
                    style: const TextStyle(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendedTag extends StatelessWidget {
  const _RecommendedTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Rekomendasi',
        style: TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EstimateTag extends StatelessWidget {
  const _EstimateTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Estimasi',
        style: TextStyle(color: AppColors.muted, fontSize: 10),
      ),
    );
  }
}
