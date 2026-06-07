import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> saveExcelFile(String fileName, List<int> bytes) async {
  final directory = await getApplicationDocumentsDirectory();
  final filePath = '${directory.path}/$fileName';
  final file = File(filePath);
  await file.writeAsBytes(bytes);
  return filePath;
}
