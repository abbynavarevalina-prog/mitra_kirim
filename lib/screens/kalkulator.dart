import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:mitra_kirim/data/dataset_catalog.dart';
import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

class KalkulatorPage extends StatefulWidget {
  const KalkulatorPage({super.key});

  @override
  State<KalkulatorPage> createState() => _KalkulatorPageState();
}

class _KalkulatorPageState extends State<KalkulatorPage> {
  static const _provinces = DatasetCatalog.sellerProvinces;
  static const _categories = DatasetCatalog.categories;
  final _weightController = TextEditingController(text: '1');
  final _valueController = TextEditingController(text: '185000');
  String _origin = _initialOrigin;
  String _destination = 'Maluku Utara';
  String _category = _initialCategory;
  bool _useCsvSamples = false;
  bool _calculated = false;
  int _weight = 1;
  double _subsidy = 10000;
  String _selectedCourier = '';
  bool _loadingRoute = false;
  // Opsi provinsi dari backend — tujuan selalu terfilter per provinsi asal
  // supaya hanya rute yang ada datanya di dataset yang bisa dipilih.
  List<String> _originOptions = _provinces;
  List<String> _destinationOptions = _provinces;
  bool _loadingDestination = false;
  Map<String, dynamic>? _routeStats;
  List<_CourierStat> _courierStats = const [];
  Map<String, num> _riskDistribution = const {};
  // Hasil model ML (predict endpoint) — churn & estimasi nilai transaksi
  bool _loadingPredict = false;
  Map<String, dynamic>? _churnPredict;
  int? _nettoPredict;

  static const _csvSamples = [
    _CsvSample(
      id: 'TRX_07300',
      origin: 'Jawa Tengah',
      destination: 'Maluku Utara',
      category: 'Kuliner & Makanan Ringan Khas',
      value: 88000,
      label: 'Kuliner',
      risk: 'Kritis',
    ),
    _CsvSample(
      id: 'TRX_00993',
      origin: 'Banten',
      destination: 'Gorontalo',
      category: 'Kopi & Minuman Olahan',
      value: 178000,
      label: 'Kopi',
      risk: 'Kritis',
    ),
    _CsvSample(
      id: 'TRX_06324',
      origin: 'Jawa Timur',
      destination: 'Jawa Barat',
      category: 'Kriya & Kerajinan Tangan',
      value: 1390000,
      label: 'Kriya',
      risk: 'Rendah',
    ),
    _CsvSample(
      id: 'TRX_08311',
      origin: 'Bengkulu',
      destination: 'Jawa Tengah',
      category: 'Fashion Muslim & Batik',
      value: 722000,
      label: 'Batik',
      risk: 'Sedang',
    ),
  ];

  static String get _initialOrigin {
    final province = MerchantData.profile.value.province;
    return _provinces.contains(province) ? province : _provinces.first;
  }

  static String get _initialCategory {
    final category = MerchantData.profile.value.category;
    return _categories.contains(category) ? category : _categories.first;
  }

  @override
  void initState() {
    super.initState();
    _initProvinceOptions();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  Map<String, double> get _riskPercentages {
    final total = _riskDistribution.values.fold<num>(
      0,
      (sum, value) => sum + value,
    );
    if (total <= 0) return const {};
    return {
      for (final level in const ['Kritis', 'Tinggi', 'Sedang', 'Rendah'])
        level: (_riskDistribution[level] ?? 0) / total * 100,
    };
  }

  int? get _recommendedSubsidy {
    final shipping = _estimasiOngkir;
    final value = int.tryParse(_valueController.text.trim());
    if (shipping == null || value == null || value <= 0) return null;
    return (shipping - (value * .18).round()).clamp(0, shipping);
  }

  String get _shippingRatio {
    final shipping = _estimasiOngkir;
    final value = int.tryParse(_valueController.text.trim());
    if (shipping == null || value == null || value <= 0) return '—';
    return '${(shipping / value * 100).toStringAsFixed(1)}%';
  }

  /// Ambil daftar provinsi asal dari backend, lalu muat tujuan untuk asal awal.
  /// Kalau backend tidak terjangkau, pakai katalog lokal seperti sebelumnya.
  Future<void> _initProvinceOptions() async {
    try {
      final res = await ApiService.provinsiAsal();
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final list = body is Map ? body['provinsi_asal'] : null;
        if (list is List && list.isNotEmpty) {
          final origins = list.map((e) => e.toString()).toList()..sort();
          if (!mounted) return;
          setState(() {
            _originOptions = origins;
            if (!origins.contains(_origin)) _origin = origins.first;
          });
        }
      }
    } catch (_) {
      // Backend offline — tetap pakai _provinces bawaan.
    }
    await _loadDestinations(_origin);
  }

  /// Muat daftar provinsi tujuan yang punya data rute untuk [origin].
  /// Hasil selalu berpasangan dengan [_origin] sehingga tidak ada rute kosong.
  Future<void> _loadDestinations(String origin) async {
    if (mounted) setState(() => _loadingDestination = true);
    List<String>? tujuan;
    try {
      final res = await ApiService.provinsiTujuan(origin);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final list = body is Map ? body['provinsi_tujuan'] : null;
        if (list is List) {
          tujuan = list.map((e) => e.toString()).toList();
        }
      }
    } catch (_) {
      // Backend offline — fallback ke semua provinsi.
    }
    if (!mounted) return;
    setState(() {
      _loadingDestination = false;
      _destinationOptions =
          tujuan ?? List.of(_provinces);
      if (!_destinationOptions.contains(_destination)) {
        _destination = _destinationOptions.isNotEmpty
            ? _destinationOptions.first
            : '';
      }
    });
  }

  void _selectCsvSample(_CsvSample sample) {
    setState(() {
      _origin = sample.origin;
      _destination = sample.destination;
      _category = sample.category;
      _valueController.text = sample.value.toString();
      _calculated = false;
    });
    // Sinkronkan opsi tujuan dengan asal sampel untuk mode manual berikutnya.
    _loadDestinations(sample.origin);
    _calculate();
  }

  void _resetForm() {
    final origin = _originOptions.contains(_initialOrigin)
        ? _initialOrigin
        : (_originOptions.isNotEmpty ? _originOptions.first : _initialOrigin);
    setState(() {
      _origin = origin;
      _destination = '';
      _destinationOptions = const [];
      _category = _initialCategory;
      _weightController.text = '1';
      _valueController.text = '185000';
      _subsidy = 10000;
      _selectedCourier = '';
      _calculated = false;
      _routeStats = null;
      _courierStats = const [];
      _riskDistribution = const {};
      _churnPredict = null;
      _nettoPredict = null;
    });
    _loadDestinations(origin);
  }

  Future<void> _calculate() async {
    final parsedWeight = int.tryParse(_weightController.text.trim());
    if (parsedWeight == null || parsedWeight < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan berat minimal 1 kg.')),
      );
      return;
    }
    final itemValue = int.tryParse(_valueController.text.trim());
    if (itemValue == null || itemValue < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nilai barang lebih dari Rp0.')),
      );
      return;
    }
    if (!_useCsvSamples &&
        (_destination.isEmpty ||
            !_destinationOptions.contains(_destination))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih provinsi tujuan yang tersedia untuk rute ini.'),
        ),
      );
      return;
    }
    // Simpan nilai saat ini — opsi provinsi bisa berubah saat await berjalan.
    final origin = _origin;
    final destination = _destination;
    setState(() {
      _weight = parsedWeight;
      _calculated = true;
      _loadingRoute = true;
      _routeStats = null;
      _courierStats = const [];
      _riskDistribution = const {};
      _churnPredict = null;
      _nettoPredict = null;
    });
    await _loadRouteData(origin, destination);
    await _loadPrediction(origin, destination);

    final record = SavedSimulation(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'Hitung Ongkir & Risiko',
      category: _category,
      origin: origin,
      destination: destination,
      courier: _selectedCourier.isEmpty ? '-' : _selectedCourier,
      price: _estimasiOngkir ?? _priceFor(0),
      duration: _estimasiDurasi ?? '5–7 hari',
      detail:
          'Berat $parsedWeight kg • Nilai barang ${_rupiah(itemValue)} • '
          'Subsidi ongkir ${_rupiah(_subsidy.round())}.',
      createdAt: DateTime.now(),
    );
    try {
      await MerchantData.addSimulation(record);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hasil dihitung, tetapi gagal disimpan: $error'),
        ),
      );
    }
  }

  String _riskLabel = 'Risiko rendah';
  Color _riskColor = AppColors.teal;

  void _updateRisk(Map<String, dynamic>? stats) {
    final distribusi = stats?['distribusi_risiko_churn'];
    final parsed = <String, num>{
      if (distribusi is Map)
        for (final entry in distribusi.entries)
          if (entry.value is num) entry.key.toString(): entry.value as num,
    };
    _riskDistribution = parsed;
    final total = parsed.values.fold<num>(0, (sum, value) => sum + value);
    if (total <= 0) {
      _riskLabel = 'Risiko rendah';
      _riskColor = AppColors.teal;
      return;
    }
    final tinggi = (parsed['Tinggi'] ?? 0) + (parsed['Kritis'] ?? 0);
    final sedang = parsed['Sedang'] ?? 0;
    final pctTinggi = total > 0 ? tinggi / total : 0;
    final pctSedang = total > 0 ? sedang / total : 0;
    if (pctTinggi >= 0.3) {
      _riskLabel = 'Risiko tinggi';
      _riskColor = AppColors.red;
    } else if (pctTinggi + pctSedang >= 0.5) {
      _riskLabel = 'Risiko sedang';
      _riskColor = AppColors.orange;
    } else {
      _riskLabel = 'Risiko rendah';
      _riskColor = AppColors.teal;
    }
  }

  int? get _estimasiOngkir {
    final value =
        _routeStats?['estimasi_ongkir'] ?? _routeStats?['rata_rata_ongkir'];
    return value is num ? value.round() : null;
  }

  String? get _estimasiDurasi {
    final value = _routeStats?['estimasi_durasi_hari'];
    if (value is! num) return null;
    final rounded = value.roundToDouble();
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '$text hari';
  }

  Future<void> _loadRouteData(String origin, String destination) async {
    try {
      final routeRes = await ApiService.routeStats(origin, destination);
      final txRes = await ApiService.transactions({
        'provinsi_penjual': origin,
        'provinsi_pembeli': destination,
        'limit': '500',
      });
      if (!mounted) return;

      Map<String, dynamic>? stats;
      if (routeRes.statusCode == 200) {
        final body = jsonDecode(routeRes.body);
        if (body is Map<String, dynamic> && body['ditemukan'] == true) {
          stats = body;
        }
      }

      final couriers = <String, _CourierStatBuilder>{};
      if (txRes.statusCode == 200) {
        final body = jsonDecode(txRes.body);
        final rows = body is Map ? body['data'] : null;
        if (rows is List) {
          for (final row in rows.whereType<Map<String, dynamic>>()) {
            final name = row['layanan_ekspedisi']?.toString() ?? '';
            if (name.isEmpty) continue;
            final builder = couriers.putIfAbsent(
              name,
              () => _CourierStatBuilder(name),
            );
            builder.add(row);
          }
        }
      }

      final list = couriers.values.map((c) => c.build()).toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      _updateRisk(stats);
      setState(() {
        _routeStats = stats;
        _courierStats = list;
        _selectedCourier =
            stats?['kurir_terbaik']?.toString() ??
            (list.isNotEmpty ? list.first.name : '');
        _loadingRoute = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRoute = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data rute tidak dapat dimuat. Periksa koneksi.'),
        ),
      );
    }
  }

  /// Panggil endpoint /api/predict/* dengan fitur transaksi yang dirakit
  /// dari form + hasil rute. Field yang tidak ada di form diisi nilai
  /// wajar agar model tetap bisa memprediksi.
  Future<void> _loadPrediction(String origin, String destination) async {
    final itemValue = int.tryParse(_valueController.text.trim()) ?? 0;
    final ongkir = _estimasiOngkir ?? 0;
    final payload = <String, dynamic>{
      'kategori_produk': _category,
      'platform_ecommerce': 'Shopee Indonesia',
      'provinsi_penjual': origin,
      'provinsi_pembeli': destination,
      'nilai_transaksi_bruto_idr': itemValue,
      'nilai_transaksi_netto_idr': itemValue,
      'diskon_voucher_platform_idr': 0,
      'ongkos_kirim_riil_idr': ongkir,
      'subsidi_gratis_ongkir_idr': _subsidy.round(),
      'metode_pembayaran': 'ShopeePay / GoPay / OVO / DANA',
      'layanan_ekspedisi': _selectedCourier.isNotEmpty
          ? _selectedCourier
          : (_routeStats?['kurir_terbaik']?.toString() ?? 'JNE'),
      'durasi_pengiriman_hari': _routeStats?['estimasi_durasi_hari'] ?? 4,
      'status_keterlambatan_pengiriman': 'Tepat Waktu',
      'rating_produk': 4,
      'status_repeat_order': 'Tidak',
      'usia_pembeli': 30,
      'gender_pembeli': 'Perempuan',
      'timestamp_transaksi': DateTime.now().toIso8601String(),
      'indeks_sensitivitas_ongkir': itemValue > 0
          ? (ongkir / itemValue).clamp(0.0, 1.0)
          : 0.0,
    };

    setState(() => _loadingPredict = true);
    try {
      final churnRes = await ApiService.predictChurn(payload);
      final nettoRes = await ApiService.predictNetto(payload);
      if (!mounted) return;

      Map<String, dynamic>? churn;
      if (churnRes.statusCode == 200) {
        final body = jsonDecode(churnRes.body);
        if (body is Map<String, dynamic>) churn = body;
      }
      int? netto;
      if (nettoRes.statusCode == 200) {
        final body = jsonDecode(nettoRes.body);
        final value = body is Map ? body['prediksi_nilai_transaksi'] : null;
        if (value is num) netto = value.round();
      }
      setState(() {
        _churnPredict = churn;
        _nettoPredict = netto;
        _loadingPredict = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPredict = false);
    }
  }

  int _priceFor(int courierIndex) {
    final routeMultiplier = _origin == _destination ? 1 : 1.65;
    return ((12000 + courierIndex * 1800) * _weight * routeMultiplier).round();
  }

  String _rupiah(int amount) =>
      'Rp${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Pastikan nilai dropdown selalu ada di daftar opsinya (DropdownButton
    // melempar error kalau value tidak ada di items).
    final originValue = _originOptions.contains(_origin)
        ? _origin
        : (_originOptions.isNotEmpty ? _originOptions.first : _origin);
    final destOptions = _destinationOptions.isEmpty
        ? const ['-']
        : _destinationOptions;
    final destValue = destOptions.contains(_destination)
        ? _destination
        : destOptions.first;
    final churnPrediksi = _churnPredict?['prediksi']?.toString() ?? '-';
    final churnPredColor = switch (churnPrediksi) {
      'Kritis' => p.red,
      'Tinggi' || 'Sedang' => p.orange,
      _ => p.teal,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        const PageHeading(
          title: 'Kalkulator Ongkir & Risiko',
          subtitle: 'Hitung estimasi ongkir & batas subsidi aman.',
        ),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.edit_outlined),
              label: Text('Input Manual'),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.table_chart_outlined),
              label: Text('Sampel CSV 2026'),
            ),
          ],
          selected: {_useCsvSamples},
          onSelectionChanged: (selection) =>
              setState(() => _useCsvSamples = selection.first),
        ),
        const SizedBox(height: 12),
        if (_useCsvSamples) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  'Pilih Sampel Transaksi',
                  trailing: _StatusPill(
                    label: '1 ketuk hitung',
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(height: 8),
                for (final sample in _csvSamples) ...[
                  if (sample != _csvSamples.first) const SizedBox(height: 7),
                  _SampleTransactionTile(
                    sample: sample,
                    onTap: () => _selectCsvSample(sample),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (!_useCsvSamples)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final item in _categories)
                ChoiceChip(
                  label: Text(item),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  selected: item == _category,
                  onSelected: (_) => setState(() {
                    _category = item;
                    _calculated = false;
                  }),
                  backgroundColor: p.surface,
                  selectedColor: p.mint,
                  side: BorderSide(
                    color: item == _category ? p.teal : p.line,
                  ),
                  labelStyle: TextStyle(
                    color: item == _category ? p.teal : p.muted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        if (!_useCsvSamples) const SizedBox(height: 14),
        if (!_useCsvSamples)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.route_outlined, color: p.teal, size: 19),
                    const SizedBox(width: 8),
                    Text(
                      'Detail Pengiriman',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _dropdown(
                        'Provinsi Asal',
                        originValue,
                        _originOptions,
                        (value) {
                          if (value == null) return;
                          setState(() {
                            _origin = value;
                            _calculated = false;
                            _destinationOptions = const [];
                          });
                          _loadDestinations(value);
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 18, left: 7, right: 7),
                      child: Icon(
                        Icons.arrow_forward,
                        color: p.teal,
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: _dropdown(
                        'Provinsi Tujuan',
                        destValue,
                        destOptions,
                        _loadingDestination
                            ? null
                            : (value) {
                                if (value == null || value == '-') return;
                                setState(() {
                                  _destination = value;
                                  _calculated = false;
                                });
                              },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                _dropdown(
                  'Kategori Produk',
                  _category,
                  _categories,
                  (value) => setState(() {
                    _category = value!;
                    _calculated = false;
                  }),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _numberInput(
                        label: 'Berat Barang',
                        controller: _weightController,
                        hint: '1',
                        suffix: 'kg',
                        onChanged: () => setState(() => _calculated = false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _numberInput(
                        label: 'Nilai Barang',
                        controller: _valueController,
                        hint: '185000',
                        prefix: 'Rp',
                        onChanged: () => setState(() => _calculated = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Hitung & Klasifikasikan',
                        onPressed: _calculate,
                        icon: Icons.analytics_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Reset formulir',
                      onPressed: _resetForm,
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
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
                SectionTitle(
                  'Hasil Analisis Rute',
                  trailing: _StatusPill(label: _riskLabel, color: _riskColor),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Ongkir',
                        value: _estimasiOngkir != null
                            ? _rupiah(_estimasiOngkir!)
                            : (_loadingRoute ? 'Memuat…' : '-'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResultTile(
                        label: 'Estimasi Durasi',
                        value:
                            _estimasiDurasi ??
                            (_loadingRoute ? 'Memuat…' : '-'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ResultTile(
                        label: 'Kurir Terbaik',
                        value:
                            _routeStats?['kurir_terbaik']?.toString() ??
                            (_loadingRoute ? 'Memuat…' : 'Belum tersedia'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ResultTile(
                        label: 'Saran Subsidi',
                        value: _recommendedSubsidy == null
                            ? '—'
                            : _rupiah(_recommendedSubsidy!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rasio ongkir / nilai barang',
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                    Text(
                      _shippingRatio,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),
                SectionTitle(
                  'Probabilitas Risiko Rute',
                  trailing: Icon(
                    Icons.analytics_outlined,
                    color: p.teal,
                  ),
                ),
                const SizedBox(height: 8),
                if (_riskPercentages.isEmpty)
                  Text(
                    'Klasifikasi probabilitas belum tersedia dari data rute.',
                    style: TextStyle(fontSize: 11, color: p.muted),
                  )
                else
                  for (final entry in _riskPercentages.entries)
                    _RiskProbabilityBar(
                      label: entry.key,
                      percent: entry.value,
                      color: switch (entry.key) {
                        'Kritis' => p.red,
                        'Tinggi' => const Color(0xFFC87D87),
                        'Sedang' => p.orange,
                        _ => p.teal,
                      },
                    ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.line),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: p.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tarif merupakan estimasi. Harga akhir dapat berubah mengikuti kebijakan kurir.',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            color: p.muted,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  'Prediksi Model AI',
                  trailing: _StatusPill(
                    label: 'Random Forest',
                    color: p.teal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hasil model machine learning terlatih — bukan statistik rute.',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
                const SizedBox(height: 10),
                if (_loadingPredict)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_churnPredict == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Prediksi tidak tersedia. Periksa koneksi backend & login.',
                      style: TextStyle(color: p.muted, fontSize: 11),
                    ),
                  )
                else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Risiko churn (prediksi)',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      _StatusPill(label: churnPrediksi, color: churnPredColor),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final level in const [
                    'Kritis',
                    'Tinggi',
                    'Sedang',
                    'Rendah',
                  ])
                    if ((_churnPredict?['probabilitas']
                                as Map?)?[level] is num)
                      _RiskProbabilityBar(
                        label: level,
                        percent: ((_churnPredict?['probabilitas']
                                    as Map)[level] as num)
                                .toDouble() *
                            100,
                        color: switch (level) {
                          'Kritis' => p.red,
                          'Tinggi' => const Color(0xFFC87D87),
                          'Sedang' => p.orange,
                          _ => p.teal,
                        },
                      ),
                  if (_nettoPredict != null) ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Estimasi nilai transaksi',
                          style: TextStyle(color: p.muted, fontSize: 11),
                        ),
                        Text(
                          _rupiah(_nettoPredict!),
                          style: TextStyle(
                            color: p.teal,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 15),
          AppCard(
            child: Column(
              children: [
                const SectionTitle('Kurir Terbaik'),
                const SizedBox(height: 6),
                if (_loadingRoute)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_courierStats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Tidak ada data kurir untuk rute ini.',
                      style: TextStyle(color: p.muted, fontSize: 11),
                    ),
                  )
                else
                  for (final stat in _courierStats)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _CourierRow(
                        name: stat.name,
                        price: _rupiah(stat.avgPrice.round()),
                        selected: stat.name == _selectedCourier,
                        duration: '${stat.avgDuration.toStringAsFixed(1)} hari',
                        subtitle:
                            '${stat.count} kirim • rating ${stat.rating.toStringAsFixed(1)} • ${stat.onTimePercent.round()}% tepat waktu',
                        isBest: stat.name == _routeStats?['kurir_terbaik'],
                        onTap: () =>
                            setState(() => _selectedCourier = stat.name),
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
                SectionTitle(
                  'Simulasi What-If',
                  trailing: Icon(Icons.tune, color: p.teal, size: 19),
                ),
                const SizedBox(height: 5),
                Text(
                  'Geser untuk melihat dampak subsidi terhadap margin.',
                  style: TextStyle(color: p.muted, fontSize: 12),
                ),
                Slider(
                  value: _subsidy,
                  min: 0,
                  max: 25000,
                  divisions: 10,
                  label: _rupiah(_subsidy.round()),
                  onChanged: (value) => setState(() => _subsidy = value),
                  activeColor: p.teal,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rp0',
                      style: TextStyle(color: p.muted, fontSize: 10),
                    ),
                    Text(
                      'Subsidi ongkir   ${_rupiah(_subsidy.round())}',
                      style: TextStyle(
                        color: p.teal,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      'Rp25.000',
                      style: TextStyle(color: p.muted, fontSize: 10),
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

  Widget _numberInput({
    required String label,
    required TextEditingController controller,
    required String hint,
    required VoidCallback onChanged,
    String? prefix,
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefix,
            suffixText: suffix,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String?>? onChanged,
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
          key: ValueKey(value),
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

class _CsvSample {
  const _CsvSample({
    required this.id,
    required this.origin,
    required this.destination,
    required this.category,
    required this.value,
    required this.label,
    required this.risk,
  });

  final String id;
  final String origin;
  final String destination;
  final String category;
  final int value;
  final String label;
  final String risk;
}

class _SampleTransactionTile extends StatelessWidget {
  const _SampleTransactionTile({required this.sample, required this.onTap});

  final _CsvSample sample;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final riskColor = switch (sample.risk) {
      'Kritis' => p.red,
      'Sedang' => p.orange,
      _ => p.teal,
    };
    return Material(
      color: p.surfaceSubtle,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: p.line),
          ),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: p.teal,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sample.id} • ${sample.origin} → ${sample.destination}',
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${sample.label} • Rp${sample.value}',
                      style: TextStyle(
                        fontSize: 10,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _StatusPill(label: sample.risk, color: riskColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _RiskProbabilityBar extends StatelessWidget {
  const _RiskProbabilityBar({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 11)),
              ),
              Text(
                '${percent.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (percent / 100).clamp(0, 1),
            minHeight: 7,
            color: color,
            backgroundColor: context.palette.line,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: p.muted, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: p.ink,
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

class _CourierStat {
  const _CourierStat({
    required this.name,
    required this.avgPrice,
    required this.avgDuration,
    required this.rating,
    required this.onTimePercent,
    required this.count,
  });

  final String name;
  final double avgPrice;
  final double avgDuration;
  final double rating;
  final double onTimePercent;
  final int count;
}

class _CourierStatBuilder {
  _CourierStatBuilder(this.name);

  final String name;
  int _count = 0;
  double _priceSum = 0;
  double _durationSum = 0;
  double _ratingSum = 0;
  int _onTime = 0;

  void add(Map<String, dynamic> row) {
    _count++;
    final price = row['ongkos_kirim_riil_idr'];
    if (price is num) _priceSum += price.toDouble();
    final duration = row['durasi_pengiriman_hari'];
    if (duration is num) _durationSum += duration.toDouble();
    final rating = row['rating_produk'];
    if (rating is num) _ratingSum += rating.toDouble();
    if (row['status_keterlambatan_pengiriman'] == 'Tepat Waktu') _onTime++;
  }

  _CourierStat build() => _CourierStat(
    name: name,
    avgPrice: _count > 0 ? _priceSum / _count : 0,
    avgDuration: _count > 0 ? _durationSum / _count : 0,
    rating: _count > 0 ? _ratingSum / _count : 0,
    onTimePercent: _count > 0 ? _onTime / _count * 100 : 0,
    count: _count,
  );
}

class _CourierRow extends StatelessWidget {
  const _CourierRow({
    required this.name,
    required this.price,
    required this.duration,
    required this.subtitle,
    required this.isBest,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String price;
  final String duration;
  final String subtitle;
  final bool isBest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
                ? p.mint.withValues(alpha: p.isDark ? .85 : .65)
                : p.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? p.teal : p.line,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: selected ? p.teal : p.orange,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isBest) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.buttonTeal,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Terbaik',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'Estimasi $duration',
                      style: TextStyle(
                        fontSize: 10,
                        color: p.muted,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price,
                style: TextStyle(
                  color: p.teal,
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
