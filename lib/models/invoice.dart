import 'invoice_item.dart';

class Invoice {
  String id;
  String buyerName;
  List<InvoiceItem> items;
  DateTime createdAt;
  double totalDiscount;

  Invoice({
    required this.id,
    required this.buyerName,
    required this.items,
    required this.createdAt,
    required this.totalDiscount,
  });

  double get totalPrice {
    return items.fold(0, (sum, item) => sum + item.totalPrice);
  }

  double get subtotal {
    return items.fold(
      0,
      (sum, item) => sum + (item.quantity * item.pricePerUnit),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'buyerName': buyerName,
    'items': items.map((item) => item.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'totalDiscount': totalDiscount,
  };

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'] as String,
      buyerName: json['buyerName'] as String,
      items: (json['items'] as List)
          .map((item) => InvoiceItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      totalDiscount: (json['totalDiscount'] as num?)?.toDouble() ?? 0,
    );
  }
}
