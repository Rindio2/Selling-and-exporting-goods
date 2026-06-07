import 'dart:convert';

import 'package:excel/excel.dart';

import '../models/product_catalog_item.dart';
import 'product_catalog_storage.dart';

class ImportResult {
  final int parsedRows;
  final int savedCount;
  final int skippedCount;

  ImportResult({
    required this.parsedRows,
    required this.savedCount,
    required this.skippedCount,
  });
}

class ProductCatalogService {
  Future<List<ProductCatalogItem>> getAllProducts() async {
    try {
      final contents = await readProductCatalogJson();
      if (contents == null || contents.trim().isEmpty) {
        return [];
      }

      final jsonData = jsonDecode(contents) as List;
      final products = jsonData
          .map(
            (item) => ProductCatalogItem.fromJson(item as Map<String, dynamic>),
          )
          .where((item) => item.productName.trim().isNotEmpty)
          .toList();
      products.sort(_sortProducts);
      return products;
    } catch (e) {
      return [];
    }
  }

  Future<void> saveProduct(ProductCatalogItem product) async {
    final products = await getAllProducts();
    final index = products.indexWhere((item) => item.id == product.id);
    if (index == -1) {
      products.add(product);
    } else {
      products[index] = product;
    }
    await _writeProducts(products);
  }

  Future<void> deleteProduct(String id) async {
    final products = await getAllProducts();
    products.removeWhere((item) => item.id == id);
    await _writeProducts(products);
  }

  Future<void> deleteAllProducts() async {
    await _writeProducts([]);
  }

  Future<ImportResult> importFromExcelBytes(List<int> bytes) async {
    final parseResult = _parseProductsFromExcel(bytes);
    final imported = parseResult['products'] as List<ProductCatalogItem>;
    final parsedRows = parseResult['parsedRows'] as int;

    if (imported.isEmpty) {
      return ImportResult(
        parsedRows: parsedRows,
        savedCount: 0,
        skippedCount: parsedRows,
      );
    }

    final products = await getAllProducts();
    final byKey = {
      for (final product in products)
        _productKey(product.productName, product.unit): product,
    };

    for (final product in imported) {
      final key = _productKey(product.productName, product.unit);
      final existing = byKey[key];
      if (existing == null) {
        byKey[key] = product;
      } else {
        existing.productName = product.productName;
        existing.unit = product.unit;
        existing.price = product.price;
      }
    }

    await _writeProducts(byKey.values.toList());
    final saved = imported.length;
    final skipped = parsedRows - saved;
    return ImportResult(
      parsedRows: parsedRows,
      savedCount: saved,
      skippedCount: skipped < 0 ? 0 : skipped,
    );
  }

  Map<String, dynamic> _parseProductsFromExcel(List<int> bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      return {'products': <ProductCatalogItem>[], 'parsedRows': 0};
    }

    final products = <String, ProductCatalogItem>{};
    int totalParsedRows = 0;
    for (final sheet in excel.tables.values) {
      final sheetResult = _parseProductsFromRows(sheet.rows);
      final sheetProducts = sheetResult['products'] as List<ProductCatalogItem>;
      final sheetParsed = sheetResult['parsedRows'] as int;
      totalParsedRows += sheetParsed;
      for (final product in sheetProducts) {
        products[_productKey(product.productName, product.unit)] = product;
      }
    }

    return {
      'products': products.values.toList()..sort(_sortProducts),
      'parsedRows': totalParsedRows,
    };
  }

  Map<String, dynamic> _parseProductsFromRows(List<List<Data?>> rows) {
    if (rows.isEmpty) {
      return {'products': <ProductCatalogItem>[], 'parsedRows': 0};
    }

    // Find a header row that contains at least product name and one of price or unit.
    final headerRowIndex = rows.indexWhere((row) {
      final hasName = _findColumn(row, _productNameHeaders) >= 0;
      final hasPrice = _findColumn(row, _priceHeaders) >= 0;
      final hasUnit = _findColumn(row, _unitHeaders) >= 0;
      return hasName && (hasPrice || hasUnit);
    });
    if (headerRowIndex == -1) {
      return {'products': <ProductCatalogItem>[], 'parsedRows': 0};
    }

    final nameIndex = _findColumn(rows[headerRowIndex], _productNameHeaders);
    final priceIndex = _findColumn(rows[headerRowIndex], _priceHeaders);
    final unitIndex = _findColumn(rows[headerRowIndex], _unitHeaders);
    final products = <String, ProductCatalogItem>{};
    int parsedRows = 0;

    for (var i = headerRowIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      parsedRows += 1;
      final productName = _clean(_valueAt(row, nameIndex));
      // unit or price may be missing; accept empty unit or zero price
      final unit = _clean(_valueAt(row, unitIndex));
      final price = _parsePrice(_valueAt(row, priceIndex));

      // Require at least a product name. If unit is missing leave empty string.
      if (productName.isEmpty) {
        continue;
      }

      // Limit obviously invalid price values but allow price == 0 when missing
      if (price < 0 || price > 1000000000) {
        continue;
      }

      products[_productKey(productName, unit)] = ProductCatalogItem(
        id: _createId(productName, unit),
        productName: productName,
        unit: unit,
        price: price,
      );
    }

    return {
      'products': products.values.toList()..sort(_sortProducts),
      'parsedRows': parsedRows,
    };
  }

  static const _productNameHeaders = {
    'tenhang',
    'tenhanghoa',
    'tensanpham',
    'hanghoa',
    'tenhh',
    'tenmathang',
    'sanpham',
  };

  static const _priceHeaders = {
    'giaban',
    'giabanle',
    'dongia',
    'gianhap',
    'gia',
  };

  static const _unitHeaders = {'dvt', 'donvi', 'donvitinh'};

  int _findColumn(List<Data?> row, Set<String> aliases) {
    for (final cell in row) {
      final label = _normalizeHeader(cell?.value);
      if (cell != null && aliases.contains(label)) {
        return cell.colIndex;
      }
    }
    return -1;
  }

  dynamic _valueAt(List<Data?> row, int columnIndex) {
    if (columnIndex < 0) {
      return null;
    }

    for (final cell in row) {
      if (cell?.colIndex == columnIndex) {
        return cell?.value;
      }
    }

    return null;
  }

  double parseImportedPriceForTest(dynamic value) => _parsePrice(value);

  double _parsePrice(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    final rawText = _clean(value);
    final excelSerialPrice = _parseExcelSerialDatePrice(rawText);
    if (excelSerialPrice != null) {
      return excelSerialPrice;
    }

    final text = rawText
        .replaceAll(RegExp(r'[^0-9,.-]'), '')
        .replaceAll('-', '');
    if (text.isEmpty) {
      return 0;
    }

    final normalized = _normalizePriceText(text);
    return double.tryParse(normalized) ?? 0;
  }

  double? _parseExcelSerialDatePrice(String text) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}T').hasMatch(text)) {
      return null;
    }

    final date = DateTime.tryParse(text);
    if (date == null) {
      return null;
    }

    final excelBaseDate = DateTime(1899, 12, 30);
    final milliseconds = date.difference(excelBaseDate).inMilliseconds;
    if (milliseconds < 0) {
      return null;
    }

    return milliseconds / Duration.millisecondsPerDay;
  }

  String _normalizePriceText(String text) {
    final hasComma = text.contains(',');
    final hasDot = text.contains('.');
    if (hasComma && hasDot) {
      final lastComma = text.lastIndexOf(',');
      final lastDot = text.lastIndexOf('.');
      final decimalSeparator = lastComma > lastDot ? ',' : '.';
      final thousandSeparator = decimalSeparator == ',' ? '.' : ',';
      return text
          .replaceAll(thousandSeparator, '')
          .replaceAll(decimalSeparator, '.');
    }

    if (hasDot) {
      return _normalizeSingleSeparatorPrice(text, '.');
    }

    if (hasComma) {
      return _normalizeSingleSeparatorPrice(text, ',');
    }

    return text;
  }

  String _normalizeSingleSeparatorPrice(String text, String separator) {
    final parts = text.split(separator);
    if (parts.length == 1) {
      return text;
    }

    final allGroupsAfterFirstAreThousands = parts
        .skip(1)
        .every((part) => part.length == 3);
    if (allGroupsAfterFirstAreThousands && parts.length > 2) {
      return parts.join();
    }

    final fraction = parts.last;
    if (fraction.length == 3 && parts.first.length <= 3) {
      return parts.join();
    }

    return '${parts.take(parts.length - 1).join()}.$fraction';
  }

  String _clean(dynamic value) {
    return (value?.toString() ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _normalizeHeader(dynamic value) {
    final text = _clean(value).toLowerCase();
    final withoutAccents = text
        .replaceAll(RegExp('[àáạảãâầấậẩẫăằắặẳẵ]'), 'a')
        .replaceAll(RegExp('[èéẹẻẽêềếệểễ]'), 'e')
        .replaceAll(RegExp('[ìíịỉĩ]'), 'i')
        .replaceAll(RegExp('[òóọỏõôồốộổỗơờớợởỡ]'), 'o')
        .replaceAll(RegExp('[ùúụủũưừứựửữ]'), 'u')
        .replaceAll(RegExp('[ỳýỵỷỹ]'), 'y')
        .replaceAll('đ', 'd');
    return withoutAccents.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  String _productKey(String productName, String unit) {
    return '${_clean(productName).toLowerCase()}|${_clean(unit).toLowerCase()}';
  }

  String _createId(String productName, String unit) {
    final raw = _productKey(productName, unit);
    return raw
        .replaceAll(RegExp(r'[^a-z0-9à-ỹ|]+', caseSensitive: false), '-')
        .replaceAll('|', '_');
  }

  int _sortProducts(ProductCatalogItem a, ProductCatalogItem b) {
    final nameCompare = a.productName.toLowerCase().compareTo(
      b.productName.toLowerCase(),
    );
    if (nameCompare != 0) {
      return nameCompare;
    }
    return a.unit.toLowerCase().compareTo(b.unit.toLowerCase());
  }

  Future<void> _writeProducts(List<ProductCatalogItem> products) async {
    products.sort(_sortProducts);
    final jsonData = products.map((product) => product.toJson()).toList();
    await writeProductCatalogJson(jsonEncode(jsonData));
  }
}
