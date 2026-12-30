import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DesktopDatabase {
  static Future<void> initialize({String? dataDirectory}) async {
    if (!Platform.isWindows) return;
    if (dataDirectory != null &&
        (dataDirectory.trim().isEmpty || !path.isAbsolute(dataDirectory))) {
      throw const FormatException('Use an absolute data directory.');
    }
    final support = dataDirectory == null
        ? await getApplicationSupportDirectory()
        : Directory(dataDirectory);
    final databases = Directory(path.join(support.absolute.path, 'databases'));
    await databases.create(recursive: true);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await databaseFactory.setDatabasesPath(databases.path);
  }
}
