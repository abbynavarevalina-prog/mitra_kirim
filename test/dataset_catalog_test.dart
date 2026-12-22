import 'package:flutter_test/flutter_test.dart';
import 'package:mitra_kirim/data/dataset_catalog.dart';

void main() {
  test('catalog options match the categories and seller provinces in CSV', () {
    expect(DatasetCatalog.categories, hasLength(7));
    expect(DatasetCatalog.sellerProvinces, hasLength(38));
    expect(
      DatasetCatalog.categories,
      containsAll([
        'Kopi & Minuman Olahan',
        'Kuliner & Makanan Ringan Khas',
        'Peralatan Rumah Tangga Lokal',
      ]),
    );
    expect(DatasetCatalog.sellerProvinces, contains('Papua Barat Daya'));
    expect(DatasetCatalog.sellerProvinces, contains('Kep. Bangka Belitung'));
  });
}
