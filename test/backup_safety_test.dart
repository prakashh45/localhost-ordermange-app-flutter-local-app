import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final service = DatabaseService.instance;
  late Directory fixture;
  setUp(() async {
    await service.close();
    fixture = await Directory.systemTemp.createTemp('tap_tally_backup_');
    await databaseFactory.setDatabasesPath(fixture.path);
  });
  tearDown(() => service.close());

  test('v1 and v3 upgrade without changing products or losing profile data',
      () async {
    for (final version in [1, 3]) {
      await service.close();
      final directory =
          await Directory.systemTemp.createTemp('tap_tally_v${version}_');
      await databaseFactory.setDatabasesPath(directory.path);
      var database = await service.db;
      final before = await database.query('products', orderBy: 'id');
      if (version == 1) {
        await database
            .execute('ALTER TABLE stock_transactions DROP COLUMN order_id');
        await database.execute('DROP TABLE business_profile');
      } else {
        await service.saveBusinessProfile(
            'Legacy profile', Uint8List.fromList([1]));
      }
      for (final table in [
        'token_metadata',
        'order_line_snapshots',
        'token_edits',
        'app_settings',
        'parties',
        'order_info',
        'party_payments',
        'purchases',
        'purchase_items',
        'product_settings',
      ]) {
        await database.execute('DROP TABLE $table');
      }
      await database.setVersion(version);
      await service.close();
      database = await service.db;
      expect(await database.getVersion(), 5);
      expect(await database.query('products', orderBy: 'id'), before);
      expect(
          directory
              .listSync()
              .where((file) => file.path.contains('.pre_v${version}_')),
          hasLength(1));
      if (version == 3) {
        expect((await service.getBusinessProfile())!['restaurant_name'],
            'Legacy profile');
      }
    }
  });
  test('corrupt, incomplete and future backups are rejected before replacement',
      () async {
    final counts = await service.getDatabaseCounts();
    final corrupt = File(path.join(fixture.path, 'corrupt.db'));
    await corrupt.writeAsString('Not a database');
    expect(await service.validateBackupFile(corrupt.path), isFalse);
    final malformedPath = path.join(fixture.path, 'malformed.db');
    final malformed =
        await openDatabase(malformedPath, version: 4, onCreate: (db, _) async {
      for (final table in [
        'tables',
        'customers',
        'categories',
        'products',
        'orders',
        'order_items',
        'payments',
        'stock_transactions'
      ]) {
        await db.execute('CREATE TABLE $table(id INTEGER)');
      }
    });
    await malformed.close();
    expect(await service.validateBackupFile(malformedPath), isFalse);
    final futurePath = path.join(fixture.path, 'future.db');
    await service.createDatabaseBackup(futurePath);
    final future = await openDatabase(futurePath, singleInstance: false);
    await future.setVersion(99);
    await future.close();
    expect(await service.validateBackupFile(futurePath), isFalse);
    await expectLater(service.restoreDatabase(corrupt.path), throwsException);
    expect(await service.getDatabaseCounts(), counts);
    await expectLater(service.restoreDatabase(await service.databasePath),
        throwsFormatException);
    expect(await service.getDatabaseCounts(), counts);
  });
  test('restore retains previous data and exports keep existing files intact',
      () async {
    final bytes = Uint8List.fromList([1]);
    await service.saveBusinessProfile('Exported profile', bytes);
    final backup = path.join(fixture.path, 'export.db');
    await service.createDatabaseBackup(backup);
    await expectLater(
        service.createDatabaseBackup(backup), throwsFormatException);
    await service.saveBusinessProfile('Previous profile', bytes);
    await service.restoreDatabase(backup);
    expect((await service.getBusinessProfile())!['restaurant_name'],
        'Exported profile');
    final rollback = fixture
        .listSync()
        .whereType<File>()
        .singleWhere((file) => file.path.contains('.restore_backup_'));
    final old = await openDatabase(rollback.path,
        readOnly: true, singleInstance: false);
    expect((await old.query('business_profile')).single['restaurant_name'],
        'Previous profile');
    await old.close();
  });
}
