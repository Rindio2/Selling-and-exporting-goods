import 'dart:io';

import 'package:path_provider/path_provider.dart';

const String _filename = 'product_catalog.json';

Future<File> get _localFile async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/$_filename');
}

Future<String?> readProductCatalogJson() async {
  final file = await _localFile;
  if (!file.existsSync()) {
    return null;
  }

  return file.readAsString();
}

Future<void> writeProductCatalogJson(String value) async {
  final file = await _localFile;
  await file.writeAsString(value);
}
