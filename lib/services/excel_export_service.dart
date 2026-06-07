import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import 'excel_file_saver.dart';

class ExcelExportService {
  Future<String> exportInvoicesToExcel(
    List<Invoice> invoices, {
    DateTime? reportDate,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];

    // Add header
    sheet.appendRow(['Tên Hàng', 'Số Lượng', 'Đơn Vị']);

    final summaries = _summarizeSoldItems(invoices);
    for (final summary in summaries) {
      sheet.appendRow([
        summary.productName,
        summary.quantity.toString(),
        summary.unit,
      ]);
    }

    sheet.setColWidth(0, 20);
    sheet.setColWidth(1, 12);
    sheet.setColWidth(2, 12);

    final dateString = DateFormat(
      'yyyy-MM-dd',
    ).format(reportDate ?? DateTime.now());
    final fileName = 'sold_items_$dateString.xlsx';

    return saveExcelFile(fileName, excel.encode()!);
  }

  List<_SoldItemSummary> _summarizeSoldItems(List<Invoice> invoices) {
    final summaries = <String, _SoldItemSummary>{};

    for (final invoice in invoices) {
      for (final item in invoice.items) {
        final productName = _cleanLabel(item.productName);
        final unit = _cleanLabel(item.unit);
        if (productName.isEmpty || unit.isEmpty) {
          continue;
        }

        final key = '${productName.toLowerCase()}|${unit.toLowerCase()}';
        final current = summaries[key];
        if (current == null) {
          summaries[key] = _SoldItemSummary.fromItem(
            item,
            productName: productName,
            unit: unit,
          );
        } else {
          current.quantity += item.quantity;
        }
      }
    }

    final result = summaries.values.toList();
    result.sort((a, b) {
      final productCompare = a.productName.toLowerCase().compareTo(
        b.productName.toLowerCase(),
      );
      if (productCompare != 0) {
        return productCompare;
      }

      return a.unit.toLowerCase().compareTo(b.unit.toLowerCase());
    });
    return result;
  }

  String _cleanLabel(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class _SoldItemSummary {
  _SoldItemSummary({
    required this.productName,
    required this.quantity,
    required this.unit,
  });

  factory _SoldItemSummary.fromItem(
    InvoiceItem item, {
    required String productName,
    required String unit,
  }) {
    return _SoldItemSummary(
      productName: productName,
      quantity: item.quantity,
      unit: unit,
    );
  }

  final String productName;
  int quantity;
  final String unit;
}
