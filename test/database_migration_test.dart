import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'sample_product.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final service = DatabaseService.instance;
  late Directory fixture;

  setUp(() async {
    await service.close();
    fixture = await Directory.systemTemp.createTemp('tap_tally_migration_');
    await databaseFactory.setDatabasesPath(fixture.path);
  });
  tearDown(() => service.close());

  test('v2 upgrade preserves every legacy row and retains the old database',
      () async {
    // Build the legacy schema using the current schema, then remove the only
    // v3 addition. The remaining eight tables have the original v2 structure.
    var database = await service.db;
    final customerId = await service.createCustomer(1, 'Fixture customer');
    final orderId = await service.getDraftOrderId(customerId);
    await addSampleProduct();
    await service.addItem(orderId!, (await service.getProducts()).first);
    await service.finalizeOrder(orderId, 'Cash', 'FIXTURE-001');
    for (final table in [
      'business_profile',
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
    await database.setVersion(2);
    final before = <String, List<Map<String, Object?>>>{};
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
      before[table] = await database.query(table, orderBy: 'id');
    }
    await service.close();

    database = await service.db;
    expect(await database.getVersion(), 5);
    for (final entry in before.entries) {
      expect(await database.query(entry.key, orderBy: 'id'), entry.value,
          reason: '${entry.key} must survive unchanged');
    }
    expect(await service.getBusinessProfile(), isNull);
    final copies = fixture
        .listSync()
        .whereType<File>()
        .where(
          (file) => path.basename(file.path).contains('.pre_v2_'),
        )
        .toList();
    expect(copies, hasLength(1));
    final original = await openDatabase(copies.single.path,
        readOnly: true, singleInstance: false);
    expect(await original.getVersion(), 2);
    expect((await original.query('payments')).single['bill_no'], 'FIXTURE-001');
    await original.close();
  });

  test('a new install has tables and categories but no dishes', () async {
    expect(await service.getProducts(), isEmpty);
    expect(await service.getCategories(), isNotEmpty);
    expect((await service.getDatabaseCounts())['tables'], 8);
  });

  test('business name and logo survive restart and SQLite backup/restore',
      () async {
    final logo = Uint8List.fromList([1, 2, 3, 4]);
    await service.saveBusinessProfile('  Test restaurant  ', logo);
    final counts = await service.getDatabaseCounts();
    await service.close();
    expect((await service.getBusinessProfile())!['restaurant_name'],
        'Test restaurant');
    expect((await service.getBusinessProfile())!['logo'], logo);
    final backup = path.join(fixture.path, 'fixture_backup.db');
    await service.createDatabaseBackup(backup);
    await service.saveBusinessProfile('Changed restaurant', logo);
    await service.restoreDatabase(backup);
    expect((await service.getBusinessProfile())!['restaurant_name'],
        'Test restaurant');
    expect((await service.getBusinessProfile())!['logo'], logo);
    expect(await service.getDatabaseCounts(), counts);
  });

  test('invalid profile is rejected without replacing existing data', () async {
    final logo = Uint8List.fromList([1]);
    await service.saveBusinessProfile('Original', logo);
    await expectLater(
        service.saveBusinessProfile(' ', logo), throwsArgumentError);
    await expectLater(
        service.saveBusinessProfile('New', Uint8List(0)), throwsArgumentError);
    expect(
        (await service.getBusinessProfile())!['restaurant_name'], 'Original');
  });
}
