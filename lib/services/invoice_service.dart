import 'dart:convert';
import '../models/invoice.dart';
import 'invoice_storage.dart';

class InvoiceService {
  Future<List<Invoice>> getAllInvoices() async {
    try {
      final contents = await readInvoicesJson();
      if (contents == null || contents.trim().isEmpty) {
        return [];
      }
      final jsonData = jsonDecode(contents) as List;
      return jsonData
          .map((item) => Invoice.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Invoice>> getInvoicesToday() async {
    return getInvoicesByDate(DateTime.now());
  }

  Future<List<Invoice>> getInvoicesByDate(DateTime date) async {
    final selectedDate = DateTime(date.year, date.month, date.day);
    final allInvoices = await getAllInvoices();

    return allInvoices.where((invoice) {
      final invoiceDate = DateTime(
        invoice.createdAt.year,
        invoice.createdAt.month,
        invoice.createdAt.day,
      );
      return invoiceDate == selectedDate;
    }).toList();
  }

  Future<void> saveInvoice(Invoice invoice) async {
    final allInvoices = await getAllInvoices();
    allInvoices.add(invoice);
    await _writeInvoices(allInvoices);
  }

  Future<void> updateInvoice(Invoice invoice) async {
    final allInvoices = await getAllInvoices();
    final index = allInvoices.indexWhere((item) => item.id == invoice.id);
    if (index == -1) {
      allInvoices.add(invoice);
    } else {
      allInvoices[index] = invoice;
    }
    await _writeInvoices(allInvoices);
  }

  Future<void> deleteInvoice(String id) async {
    final allInvoices = await getAllInvoices();
    allInvoices.removeWhere((invoice) => invoice.id == id);
    await _writeInvoices(allInvoices);
  }

  Future<void> deleteAllInvoices() async {
    await _writeInvoices([]);
  }

  Future<void> deleteInvoicesByDate(DateTime date) async {
    final selectedDate = DateTime(date.year, date.month, date.day);
    final allInvoices = await getAllInvoices();
    allInvoices.removeWhere((invoice) {
      final invoiceDate = DateTime(
        invoice.createdAt.year,
        invoice.createdAt.month,
        invoice.createdAt.day,
      );
      return invoiceDate == selectedDate;
    });
    await _writeInvoices(allInvoices);
  }

  Future<void> _writeInvoices(List<Invoice> invoices) async {
    final jsonData = invoices.map((invoice) => invoice.toJson()).toList();
    await writeInvoicesJson(jsonEncode(jsonData));
  }
}
