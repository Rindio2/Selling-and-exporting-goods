import 'package:flutter_test/flutter_test.dart';
import 'package:rindi_app/services/product_catalog_service.dart';

void main() {
  test('parses Excel date-formatted price back to serial number', () {
    final service = ProductCatalogService();

    expect(service.parseImportedPriceForTest('2023-03-15T00:00:00.000'), 45000);
    expect(
      service.parseImportedPriceForTest('3761-10-09T00:00:00.000'),
      680000,
    );
  });
}
