import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:mitra_kirim/data/dataset_catalog.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class KurirPage extends StatefulWidget {
  const KurirPage({super.key, this.initialOrigin = '', this.category = ''});

  final String initialOrigin;
  final String category;

  @override
  State<KurirPage> createState() => _KurirPageState();
}

class _KurirPageState extends State<KurirPage> {
  List<_CourierOption> _couriers = const [];
  bool _loading = true;
  String? _loadError;

  String _selectedCourier = '';
  String _origin = DatasetCatalog.sellerProvinces.first;
  String _destination = 'Maluku Utara';

  @override
  void initState() {
    super.initState();
    if (DatasetCatalog.sellerProvinces.contains(widget.initialOrigin)) {
      _origin = widget.initialOrigin;
    }
    _loadCouriers();
  }

  Future<void> _loadCouriers() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final statsRes = await ApiService.routeStats(_origin, _destination);
      final txRes = await ApiService.transactions({
        'provinsi_penjual': _origin,
        'provinsi_pembeli': _destination,
        'limit': '500',
      });
      if (!mounted) return;

      String? best;
      if (statsRes.statusCode == 200) {
        final body = jsonDecode(statsRes.body);
        if (body is Map<String, dynamic> && body['ditemukan'] == true) {
          best = body['kurir_terbaik']?.toString();
        }
      }

      final grouped = <String, _CourierAgg>{};
      if (txRes.statusCode == 200) {
        final body = jsonDecode(txRes.body);
        final rows = body is Map ? body['data'] : null;
        if (rows is List) {
          for (final row in rows.whereType<Map<String, dynamic>>()) {
            final name = row['layanan_ekspedisi']?.toString() ?? '';
            if (name.isEmpty) continue;
            grouped.putIfAbsent(name, () => _CourierAgg(name)).add(row);
          }
        }
      }

      final list = grouped.values.map((a) => a.toOption(best)).toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      setState(() {
        _couriers = list;
        _selectedCourier = best ?? (list.isNotEmpty ? list.first.name : '');
        _loading = false;
        if (list.isEmpty) {
          _loadError =
              'Tidak ada data kurir untuk rute $_origin → $_destination.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Data kurir tidak dapat dimuat. Periksa koneksi.';
      });
    }
  }

  Future<void> _saveSelection() async {
    if (_selectedCourier.isEmpty) return;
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
                  (value) {
                    setState(() => _origin = value);
                    _loadCouriers();
                  },
                ),
                const SizedBox(height: 12),
                _provinceDropdown(
                  'Provinsi Tujuan',
                  _destination,
                  (value) {
                    setState(() => _destination = value);
                    _loadCouriers();
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Kategori toko: ${widget.category.isEmpty ? 'Belum diatur' : widget.category}',
                    style: TextStyle(
                      color: context.themeMuted,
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
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_loadError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _loadError!,
                style: TextStyle(color: context.themeMuted, fontSize: 12),
              ),
            )
          else
            for (final courier in _couriers) ...[
              _CourierCard(
                courier: courier,
                selected: courier.name == _selectedCourier,
                onTap: () =>
                    setState(() => _selectedCourier = courier.name),
              ),
              const SizedBox(height: 10),
            ],
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
              'Tarif dan durasi merupakan estimasi, dapat berubah sesuai layanan dan kebijakan kurir.',
              style: TextStyle(
                color: context.themeMuted,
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
    required this.count,
    this.recommended = false,
  });

  final String name;
  final String service;
  final String rating;
  final String estimate;
  final String price;
  final String description;
  final IconData icon;
  final int count;
  final bool recommended;
}

class _CourierAgg {
  _CourierAgg(this.name);

  final String name;
  int count = 0;
  double priceSum = 0;
  double durationSum = 0;
  double ratingSum = 0;
  int onTime = 0;

  void add(Map<String, dynamic> row) {
    count++;
    final price = row['ongkos_kirim_riil_idr'];
    if (price is num) priceSum += price.toDouble();
    final duration = row['durasi_pengiriman_hari'];
    if (duration is num) durationSum += duration.toDouble();
    final rating = row['rating_produk'];
    if (rating is num) ratingSum += rating.toDouble();
    if (row['status_keterlambatan_pengiriman'] == 'Tepat Waktu') onTime++;
  }

  _CourierOption toOption(String? best) {
    final avgPrice = count > 0 ? priceSum / count : 0;
    final avgDuration = count > 0 ? durationSum / count : 0;
    final avgRating = count > 0 ? ratingSum / count : 0;
    final onTimePct = count > 0 ? onTime / count * 100 : 0;
    final rupiah =
        'Rp${avgPrice.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
    final durasi = avgDuration == avgDuration.roundToDouble()
        ? avgDuration.toStringAsFixed(0)
        : avgDuration.toStringAsFixed(1);
    return _CourierOption(
      name: name,
      service: '$count kirim',
      rating: avgRating.toStringAsFixed(1).replaceAll('.', ','),
      estimate: '±$durasi hari',
      price: rupiah,
      description:
          '${onTimePct.round()}% tepat waktu • ongkir & durasi rata-rata historis rute ini.',
      icon: Icons.local_shipping_outlined,
      count: count,
      recommended: name == best,
    );
  }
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
              color: selected ? context.themePrimary : context.themeLine,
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
                      color: selected
                          ? (context.isDarkTheme
                                ? AppColors.darkBackground
                                : Colors.white)
                          : (context.isDarkTheme
                                ? AppColors.darkSurface
                                : AppColors.cream),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(courier.icon, color: context.themePrimary),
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
                          style: TextStyle(
                            color: context.themeMuted,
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
                    color: selected
                        ? context.themePrimary
                        : context.themeMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                courier.description,
                style: TextStyle(
                  color: context.themeMuted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: context.themeLine),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: context.themePrimary,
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
                  Text(
                    'Estimasi ongkir',
                    style: TextStyle(color: context.themeMuted, fontSize: 10),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    courier.price,
                    style: TextStyle(
                      color: context.themePrimary,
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
        color: context.themePrimary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Rekomendasi',
        style: TextStyle(
          color: context.isDarkTheme
              ? AppColors.darkBackground
              : Colors.white,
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
        color: context.themeSubtle,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Estimasi',
        style: TextStyle(color: context.themeMuted, fontSize: 10),
      ),
    );
  }
}
