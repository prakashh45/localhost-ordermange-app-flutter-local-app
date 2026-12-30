import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

class DocumentSaveService {
  static Future<String?> savePdf(
      {required Uint8List bytes,
      required String filename,
      required String title}) async {
    final destination = await FilePicker.platform.saveFile(
        dialogTitle: title,
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: bytes);
    if (destination != null &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      // Desktop pickers return a path; mobile pickers write the supplied bytes.
      // The native dialog confirms replacement of any existing file.
      await File(destination).writeAsBytes(bytes, flush: true);
    }
    return destination;
  }
}
