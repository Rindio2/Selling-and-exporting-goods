import 'dart:io';

import 'package:path_provider/path_provider.dart';

const String _filename = 'invoices.json';

Future<File> get _localFile async {
  final directory = await getApplicationDocumentsDirectory();
  return File('${directory.path}/$_filename');
}

Future<String?> readInvoicesJson() async {
  final file = await _localFile;
  if (!file.existsSync()) {
    return null;
  }

  return file.readAsString();
}

Future<void> writeInvoicesJson(String value) async {
  final file = await _localFile;
  await file.writeAsString(value);
}
