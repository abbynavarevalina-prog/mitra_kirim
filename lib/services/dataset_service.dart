import 'dart:convert';

import 'package:mitra_kirim/data/merchant_data.dart';
import 'package:mitra_kirim/services/api_service.dart';

class DatasetSummary {
  const DatasetSummary({
    required this.totalTransactions,
    required this.averageRating,
    required this.repeatOrderPercent,
    required this.highRiskTransactions,
    required this.highRiskPercent,
  });

  final int totalTransactions;
  final double? averageRating;
  final double? repeatOrderPercent;
  final int highRiskTransactions;
  final double? highRiskPercent;

  static Future<DatasetSummary> forMerchant(MerchantProfile profile) async {
    if (profile.category.isEmpty || profile.province.isEmpty) {
      return const DatasetSummary(
        totalTransactions: 0,
        averageRating: null,
        repeatOrderPercent: null,
        highRiskTransactions: 0,
        highRiskPercent: null,
      );
    }

    final response = await ApiService.transactions({
      'kategori': profile.category,
      'provinsi_penjual': profile.province,
      'limit': '500',
    });
    if (response.statusCode != 200) {
      throw FormatException(
        'Dataset tidak dapat dimuat (HTTP ${response.statusCode}).',
      );
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['data'] is! List) {
      throw const FormatException('Format data transaksi tidak valid.');
    }

    final rows = (payload['data'] as List).whereType<Map<String, dynamic>>();
    final total = payload['total'];
    if (total is! num) {
      throw const FormatException('Jumlah transaksi tidak tersedia.');
    }

    final transactions = rows.toList();
    if (transactions.isEmpty) {
      return DatasetSummary(
        totalTransactions: total.toInt(),
        averageRating: null,
        repeatOrderPercent: null,
        highRiskTransactions: 0,
        highRiskPercent: null,
      );
    }

    final ratings = transactions
        .map((row) => row['rating_produk'])
        .whereType<num>()
        .toList();
    final repeatOrders = transactions
        .where((row) => row['status_repeat_order'] == 'Ya')
        .length;
    final highRisk = transactions.where((row) {
      final risk = row['kategori_risiko_churn'];
      return risk == 'Tinggi' || risk == 'Kritis';
    }).length;

    return DatasetSummary(
      totalTransactions: total.toInt(),
      averageRating: ratings.isEmpty
          ? null
          : ratings.reduce((sum, rating) => sum + rating) / ratings.length,
      repeatOrderPercent: repeatOrders / transactions.length * 100,
      highRiskTransactions: highRisk,
      highRiskPercent: highRisk / transactions.length * 100,
    );
  }
}
