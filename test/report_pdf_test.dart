import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:gavthan_bar_restro/models/models.dart';
import 'package:gavthan_bar_restro/services/business_service.dart';
import 'package:gavthan_bar_restro/services/database_service.dart';
import 'package:gavthan_bar_restro/services/token_service.dart';
import 'package:gavthan_bar_restro/services/report_service.dart';
import 'package:gavthan_bar_restro/services/token_pdf_service.dart';
import 'sample_product.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final storage = DatabaseService.instance;
  setUp(() async {
    await storage.close();
    final directory =
        await Directory.systemTemp.createTemp('tap_tally_reports_');
    await databaseFactory.setDatabasesPath(directory.path);
    BusinessService.instance.profile.value = null;
  });
  tearDown(() => storage.close());

  test(
      'daily review excludes drafts and next-day sales and uses original sale day after edits',
      () async {
    await addSampleProduct();
    final product = (await storage.getProducts()).single;
    final lines = [
      OrderItem(
          id: 0,
          productId: product.id,
          productName: product.name,
          unit: product.unit,
          price: product.price,
          qty: 2)
    ];
    final token = await TokenService.instance
        .get(await TokenService.instance.create(1, 'Fixture'));
    await TokenService.instance.save(token, lines, 'UPI', finalize: true);
    final db = await storage.db;
    await db.update('payments', {'paid_at': '2026-12-12T23:59:59.000'},
        where: 'order_id=?', whereArgs: [token.id]);
    await db.update('orders', {'closed_at': '2026-12-12T23:59:59.000'},
        where: 'id=?', whereArgs: [token.id]);
    await TokenService.instance.create(1, 'Draft fixture');
    final next = await TokenService.instance
        .get(await TokenService.instance.create(1, 'Next day'));
    await TokenService.instance.save(next, lines, 'Cash', finalize: true);
    await db.update('payments', {'paid_at': '2026-12-13T00:00:00.000'},
        where: 'order_id=?', whereArgs: [next.id]);
    await db.update('orders', {'closed_at': '2026-12-13T00:00:00.000'},
        where: 'id=?', whereArgs: [next.id]);
    var report = await ReportService.instance
        .load(DateTime(2026, 12, 12), DateTime(2026, 12, 12));
    expect(report.tokens.map((t) => t.id), [token.id]);
    expect(report.total, product.price * 2);
    expect(report.forMode('UPI'), report.total);
    expect(report.forMode('Cash'), 0);
    expect(report.topItems.single['qty'], 2);
    await TokenService.instance.save(
        await TokenService.instance.get(token.id),
        [
          OrderItem(
              id: 0,
              productId: product.id,
              productName: product.name,
              unit: product.unit,
              price: product.price,
              qty: 1)
        ],
        'Card',
        finalize: true);
    report = await ReportService.instance
        .load(DateTime(2026, 12, 12), DateTime(2026, 12, 12));
    expect(report.total, product.price);
    expect(report.forMode('Card'), product.price);
    expect(report.daily[DateTime(2026, 12, 12)], product.price);
    expect(report.topItems.single['qty'], 1);
    final pdf =
        await TokenPdfService.review(report.start, report.end, report.tokens);
    expect(ascii.decode(pdf.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });

  test('receipt PDFs use selected dimensions and paginate long item lists',
      () async {
    final token = TokenRecord({
      'id': 1,
      'table_id': 1,
      'table_name': 'Table 1',
      'customer_name': 'Walk-in',
      'status': 'CLOSED',
      'revision': 0,
      'mode': 'Cash',
      'total': 120,
      'created_at': '2026-12-12T12:00:00',
      'closed_at': '2026-12-12T12:00:00',
      'bill_no': 'TT-20261212-001'
    });
    final lines = List.generate(
        80,
        (i) => OrderItem(
            id: i,
            productId: i,
            productName: 'Long sample food item $i',
            unit: 'Plate',
            price: 1.5,
            qty: 1));
    final output = Directory('build/verification');
    await output.create(recursive: true);
    for (final paper in ReceiptPaper.values) {
      final bytes = await TokenPdfService.token(token, lines, paper);
      final text = latin1.decode(bytes);
      expect(text.startsWith('%PDF'), isTrue);
      final widths = RegExp(r'/MediaBox\s*\[0\s+0\s+([0-9.]+)')
          .allMatches(text)
          .map((m) => double.parse(m[1]!));
      expect(widths, isNotEmpty);
      expect(widths.first, closeTo(paper.width * 72 / 25.4, .02));
      expect(
          RegExp(r'/Type\s*/Page\b').allMatches(text).length, greaterThan(1));
      await File('${output.path}/sample-${paper.name}.pdf').writeAsBytes(bytes);
    }
    final short = await TokenPdfService.token(
        token,
        [
          OrderItem(
              id: 1,
              productId: 1,
              productName: 'Sample item',
              unit: 'Plate',
              price: 120,
              qty: 1)
        ],
        ReceiptPaper.thermal58);
    final bounds = RegExp(r'/MediaBox\s*\[0\s+0\s+([0-9.]+)\s+([0-9.]+)')
        .firstMatch(latin1.decode(short))!;
    expect(double.parse(bounds[1]!), closeTo(58 * 72 / 25.4, .02));
    expect(double.parse(bounds[2]!), lessThan(150 * 72 / 25.4),
        reason: 'Short receipts must not consume a full A4-length roll.');
  });
}
