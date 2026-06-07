import 'package:web/web.dart' as web;

const String _storageKey = 'rindi_invoices_json';

Future<String?> readInvoicesJson() async {
  return web.window.localStorage.getItem(_storageKey);
}

Future<void> writeInvoicesJson(String value) async {
  web.window.localStorage.setItem(_storageKey, value);
}
