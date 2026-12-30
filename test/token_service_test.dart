import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/models/models.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/services/token_service.dart';
import 'sample_product.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final storage = DatabaseService.instance;
  final tokens = TokenService.instance;
  late Product product;
  setUp(() async {
    await storage.close();
    final directory =
        await Directory.systemTemp.createTemp('tap_tally_tokens_');
    await databaseFactory.setDatabasesPath(directory.path);
    await addSampleProduct();
    product = (await storage.getProducts()).single;
  });
  tearDown(() => storage.close());
  OrderItem line(double qty, {double? price}) => OrderItem(
      id: 0,
      productId: product.id,
      productName: product.name,
      unit: product.unit,
      price: price ?? product.price,
      qty: qty);

  test('legacy edits invalidate a stale token editor', () async {
    final stale = await tokens.get(await tokens.create(1, 'Fixture'));
    await storage.addItem(stale.id, product);
    await expectLater(tokens.save(stale, [line(1)], 'Cash', finalize: true),
        throwsFormatException);
    expect((await storage.getOrderItems(stale.id)).single.qty, 1);
    expect((await tokens.get(stale.id)).closed, isFalse);
  });

  test('invalid stock and price inputs never change stored products', () async {
    await expectLater(
        storage.addStock(product.id, double.nan), throwsFormatException);
    await expectLater(storage.addStock(product.id, -1), throwsFormatException);
    await expectLater(
        storage.updateProduct(
            productId: product.id,
            categoryId: product.categoryId,
            name: product.name,
            unit: product.unit,
            price: double.infinity,
            lowStockAt: 5),
        throwsException);
    expect((await storage.getProducts()).first.stock, product.stock);
    expect((await storage.getProducts()).first.price, product.price);
  });

  test('sequence is unique, resets by day and reserves canceled numbers',
      () async {
    final day = DateTime(2026, 12, 12);
    final a = await storage.createCustomer(1, 'A', issuedAt: day);
    final b = await storage.createCustomer(1, 'B', issuedAt: day);
    expect((await tokens.get((await storage.getDraftOrderId(a))!)).label,
        'TT-20261212-001');
    expect((await tokens.get((await storage.getDraftOrderId(b))!)).label,
        'TT-20261212-002');
    await storage.cancelDraft(b);
    final c = await storage.createCustomer(1, 'C', issuedAt: day);
    expect((await tokens.get((await storage.getDraftOrderId(c))!)).label,
        'TT-20261212-003');
    final d = await storage.createCustomer(1, 'D',
        issuedAt: day.add(const Duration(days: 1)));
    expect((await tokens.get((await storage.getDraftOrderId(d))!)).label,
        'TT-20261213-001');
  });
  test(
      'draft does not deduct stock; completing and editing keep number and revenue consistent',
      () async {
    final id = await tokens.create(1, 'Fixture');
    final original = await tokens.get(id);
    await tokens.save(original, [line(2)], 'Cash', finalize: false);
    expect((await storage.getProducts()).first.stock, product.stock);
    var token = await tokens.get(id);
    await tokens.save(token, [line(2)], 'UPI', finalize: true);
    token = await tokens.get(id);
    expect(token.label, original.label);
    expect(token.total, product.price * 2);
    expect((await storage.getProducts()).first.stock, product.stock - 2);
    final closedAt = token.bill.finalizedAt;
    await tokens.save(token, [line(1)], 'Card', finalize: true);
    token = await tokens.get(id);
    expect(token.label, original.label);
    expect(token.bill.finalizedAt, closedAt);
    expect(token.mode, 'Card');
    expect(token.total, product.price);
    expect((await storage.getProducts()).first.stock, product.stock - 1);
    final db = await storage.db;
    expect(await db.query('payments', where: 'order_id=?', whereArgs: [id]),
        hasLength(1));
    expect(await db.query('token_edits', where: 'order_id=?', whereArgs: [id]),
        hasLength(3));
  });
  test('repeated save and insufficient aggregate stock roll back atomically',
      () async {
    final token = await tokens.get(await tokens.create(1, 'Fixture'));
    await tokens.save(token, [line(1)], 'Cash', finalize: true);
    await expectLater(tokens.save(token, [line(1)], 'Cash', finalize: true),
        throwsFormatException);
    final current = await tokens.get(token.id);
    await expectLater(
        tokens.save(current,
            [line(product.stock), line(1, price: product.price + 1)], 'Cash',
            finalize: true),
        throwsFormatException);
    expect((await tokens.get(token.id)).total, product.price);
    expect((await storage.getProducts()).first.stock, product.stock - 1);
  });
  test(
      'renaming or repricing a product does not rewrite historical line details',
      () async {
    final token = await tokens.get(await tokens.create(1, 'Fixture'));
    await tokens.save(token, [line(1)], 'Cash', finalize: true);
    await storage.updateProduct(
        productId: product.id,
        categoryId: product.categoryId,
        name: 'Renamed',
        unit: 'Piece',
        price: product.price + 10,
        lowStockAt: 5);
    final saved = (await storage.getOrderItems(token.id)).single;
    expect(saved.productName, product.name);
    expect(saved.unit, product.unit);
    expect(saved.price, product.price);
  });
}
