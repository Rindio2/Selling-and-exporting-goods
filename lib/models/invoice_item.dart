class InvoiceItem {
  String productName;
  int quantity;
  String unit;
  double pricePerUnit;
  double discount;

  InvoiceItem({
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    required this.discount,
  });

  double get totalPrice {
    final total = (quantity * pricePerUnit) - discount;
    return total < 0 ? 0 : total;
  }

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'quantity': quantity,
    'unit': unit,
    'pricePerUnit': pricePerUnit,
    'discount': discount,
  };

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      productName: json['productName'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unit: json['unit'] as String? ?? 'Cái',
      pricePerUnit: (json['pricePerUnit'] as num?)?.toDouble() ?? 0,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
    );
  }
}
