import 'package:web/web.dart' as web;

const String _storageKey = 'rindi_product_catalog_json';

Future<String?> readProductCatalogJson() async {
  return web.window.localStorage.getItem(_storageKey);
}

Future<void> writeProductCatalogJson(String value) async {
  web.window.localStorage.setItem(_storageKey, value);
}
