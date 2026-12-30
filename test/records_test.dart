import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/models/models.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/services/records_service.dart';
import 'package:gavthan_bar_restro/services/token_service.dart';
import 'sample_product.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final storage = DatabaseService.instance;
  final records = RecordsService.instance;
  final tokens = TokenService.instance;
  late Product product;

  setUp(() async {
    await storage.close();
    final directory =
        await Directory.systemTemp.createTemp('tap_tally_records_');
    await databaseFactory.setDatabasesPath(directory.path);
    await addSampleProduct();
    product = (await storage.getProducts()).single;
  });
  tearDown(() => storage.close());

  Future<Product> current() async => (await storage.getProducts()).single;
  OrderItem line(double qty) => OrderItem(
      id: 0,
      productId: product.id,
      productName: product.name,
      unit: product.unit,
      price: product.price,
      qty: qty);

  test('delivery credit bill: discount, charge, dues and cancel', () async {
    final customer = await records.saveParty(PartyKind.customer,
        name: 'Asha', phone: '9000000000', address: 'Road 1');
    final id = await tokens.create(0, 'Asha',
        type: OrderType.delivery, partyId: customer, deliveryCharge: 30);
    await tokens.save(await tokens.get(id), [line(2)], 'Credit',
        finalize: true, discountValue: 10, discountPercent: true);
    var token = await tokens.get(id);
    expect(token.table, 'Delivery');
    expect(token.total, 180 * 2 * .9 + 30);
    expect((await current()).stock, 68);
    expect((await records.party(customer)).balance, token.total);
    expect((await storage.getAllBills()).single.total, token.total);

    await records.addPayment(customer, 100, 'Cash');
    expect((await records.party(customer)).balance, token.total - 100);

    await tokens.cancel(token);
    token = await tokens.get(id);
    expect(token.cancelled, isTrue);
    expect((await current()).stock, 70);
    expect(await storage.getAllBills(), isEmpty);
    expect((await storage.todaySummary())['sales'], 0);
    expect((await records.party(customer)).balance, -100);
    await expectLater(tokens.cancel(token), throwsFormatException);
    await expectLater(tokens.save(token, [line(1)], 'Cash', finalize: true),
        throwsFormatException);
  });

  test('credit needs a customer and discount cannot exceed the bill', () async {
    final token =
        await tokens.get(await tokens.create(0, '', type: OrderType.takeAway));
    await expectLater(tokens.save(token, [line(1)], 'Credit', finalize: true),
        throwsFormatException);
    await expectLater(
        tokens.save(token, [line(1)], 'Cash',
            finalize: true, discountValue: 500),
        throwsFormatException);
    expect((await current()).stock, 70);
  });

  test('items without stock tracking can always be sold', () async {
    final db = await storage.db;
    await records.saveItemSettings(db, product.id, trackStock: false);
    final token = await tokens.get(await tokens.create(1, ''));
    await tokens.save(token, [line(500)], 'Cash', finalize: true);
    expect((await current()).stock, 70);
  });

  test('purchase adds stock, tracks the amount owed and gives profit',
      () async {
    final supplier = await records.saveParty(PartyKind.supplier, name: 'Depot');
    await records.addPurchase(supplier,
        [PurchaseLine(productId: product.id, name: 'x', qty: 10, cost: 100)],
        paid: 400);
    expect((await current()).stock, 80);
    expect((await current()).cost, 100);
    expect((await records.party(supplier)).balance, 600);

    final token = await tokens.get(await tokens.create(1, ''));
    await tokens.save(token, [line(2)], 'UPI', finalize: true);
    final today = DateTime.now();
    final summary = await records.summary(
        DateTime(today.year, today.month, today.day),
        DateTime(today.year, today.month, today.day + 1));
    expect(summary['profit'], 160);
    expect(summary['supplierDue'], 600);
    expect(summary['stockValue'], 7800);

    await records.adjustStock(product.id, -8, 'Damaged');
    expect((await current()).stock, 70);
    await expectLater(records.adjustStock(product.id, -100, 'Damaged'),
        throwsFormatException);
  });
}
