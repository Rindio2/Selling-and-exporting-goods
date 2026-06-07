class ProductCatalogItem {
  ProductCatalogItem({
    required this.id,
    required this.productName,
    required this.unit,
    required this.price,
  });

  final String id;
  String productName;
  String unit;
  double price;

  Map<String, dynamic> toJson() => {
    'id': id,
    'productName': productName,
    'unit': unit,
    'price': price,
  };

  factory ProductCatalogItem.fromJson(Map<String, dynamic> json) {
    return ProductCatalogItem(
      id: json['id'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
    );
  }
}
