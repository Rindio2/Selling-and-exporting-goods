import 'package:flutter_test/flutter_test.dart';
import 'package:rindi_app/models/invoice_item.dart';

void main() {
  test('total price never goes below zero', () {
    final item = InvoiceItem(
      productName: 'Test',
      quantity: 1,
      unit: 'Cái',
      pricePerUnit: 10000,
      discount: 20000,
    );

    expect(item.totalPrice, 0);
  });

  test('parses int and double numbers from json', () {
    final item = InvoiceItem.fromJson({
      'productName': 'Nước',
      'quantity': 2,
      'unit': 'chai',
      'pricePerUnit': 15000,
      'discount': 5000.0,
    });

    expect(item.quantity, 2);
    expect(item.pricePerUnit, 15000);
    expect(item.discount, 5000);
  });
}
