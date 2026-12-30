import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/services/desktop_database.dart';
import 'package:gavthan_bar_restro/services/document_save_service.dart';

class _SavePicker extends FilePicker {
  String? destination;
  Uint8List? receivedBytes;
  @override
  Future<String?> saveFile(
      {String? dialogTitle,
      String? fileName,
      String? initialDirectory,
      FileType type = FileType.any,
      List<String>? allowedExtensions,
      Uint8List? bytes,
      bool lockParentWindow = false}) async {
    receivedBytes = bytes;
    return destination;
  }
}

void main() {
  final storage = DatabaseService.instance;
  late Directory fixture;
  late _SavePicker picker;
  setUp(() async {
    await storage.close();
    fixture = await Directory.systemTemp.createTemp('tap_tally_windows_');
    picker = _SavePicker();
    FilePicker.platform = picker;
  });
  tearDown(() => storage.close());
  test(
      'Windows startup keeps persistent SQLite data outside the executable folder',
      () async {
    await DesktopDatabase.initialize(dataDirectory: fixture.path);
    expect(await getDatabasesPath(), path.join(fixture.path, 'databases'));
    await storage.saveBusinessProfile(
        'Desktop fixture', Uint8List.fromList([1]));
    final counts = await storage.getDatabaseCounts();
    await storage.close();
    await DesktopDatabase.initialize(dataDirectory: fixture.path);
    expect((await storage.getBusinessProfile())!['restaurant_name'],
        'Desktop fixture');
    expect(await storage.getDatabaseCounts(), counts);
  }, skip: !Platform.isWindows);
  test('desktop PDF save writes the selected file, not just its name',
      () async {
    final bytes = Uint8List.fromList([37, 80, 68, 70, 45, 49]);
    final destination = path.join(fixture.path, 'selected.pdf');
    picker.destination = destination;
    expect(await File(destination).exists(), isFalse);
    expect(
        await DocumentSaveService.savePdf(
            bytes: bytes, filename: 'selected.pdf', title: 'Save'),
        destination);
    expect(await File(destination).readAsBytes(), bytes);
    expect(picker.receivedBytes, bytes);
  }, skip: !Platform.isWindows);
  test('canceling a desktop save leaves the destination absent', () async {
    expect(
        await DocumentSaveService.savePdf(
            bytes: Uint8List.fromList([1]),
            filename: 'cancelled.pdf',
            title: 'Save'),
        isNull);
    expect(fixture.listSync(), isEmpty);
  });
}
