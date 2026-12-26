import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Lets the user choose where to save [text]; false when they cancel.
Future<bool> saveTextFile(String name, String text, String mimeType) async {
  final saved = await FilePicker.saveFile(
    fileName: name,
    bytes: Uint8List.fromList(utf8.encode(text)),
    mimeType: mimeType,
  );
  return saved != null;
}

/// The text of a file the user picks, or null when they cancel.
Future<String?> pickTextFile() async {
  final file = await FilePicker.pickFile();
  if (file == null) return null;
  return utf8.decode(await file.readAsBytes());
}
