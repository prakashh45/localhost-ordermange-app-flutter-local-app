import 'dart:typed_data';
import 'package:printing/printing.dart';
import '../models/models.dart';
import 'database_service.dart';
import 'token_pdf_service.dart';
import 'token_service.dart';

// Preserve existing screen APIs while sharing token branding and PDF layout.
class PdfService {
  static TokenRecord _record(Bill bill) => TokenRecord({
        'id': bill.orderId,
        'table_id': 0,
        'table_name': bill.tableName,
        'customer_name': bill.customerName,
        'status': 'CLOSED',
        'revision': 0,
        'mode': bill.paymentMode,
        'total': bill.total,
        'created_at': bill.createdAt,
        'closed_at': bill.finalizedAt,
        'bill_no': bill.billNo,
        'payment_id': bill.id,
      });
  static Future<ReceiptPaper?> _paper() async {
    final db = await DatabaseService.instance.db;
    final rows = await db
        .query('app_settings', where: 'key=?', whereArgs: ['receipt_paper']);
    final matches = ReceiptPaper.values
        .where((p) => rows.isNotEmpty && rows.single['value'] == p.name);
    return matches.isEmpty ? null : matches.first;
  }

  static Future<Uint8List> generateBillPdf(
          {required String restaurant,
          required Bill bill,
          required List<OrderItem> items}) async =>
      TokenPdfService.token(
          _record(bill), items, await _paper() ?? ReceiptPaper.a4,
          restaurant: restaurant);
  static Future<void> printBill(
      {required String restaurant,
      required Bill bill,
      required List<OrderItem> items}) async {
    final bytes =
        await generateBillPdf(restaurant: restaurant, bill: bill, items: items);
    await Printing.layoutPdf(
        name: 'Bill-${bill.billNo}', onLayout: (_) async => bytes);
  }

  static Future<void> shareBill(
      {required String restaurant,
      required Bill bill,
      required List<OrderItem> items}) async {
    final bytes =
        await generateBillPdf(restaurant: restaurant, bill: bill, items: items);
    await Printing.sharePdf(bytes: bytes, filename: 'Bill-${bill.billNo}.pdf');
  }

  static Future<void> printThermalBill(
      {required String restaurant,
      required Bill bill,
      required List<OrderItem> items}) async {
    final paper = await _paper();
    if (paper == null) {
      throw const FormatException(
          'Choose your paper size in More → Printer settings first.');
    }
    final bytes = await TokenPdfService.token(_record(bill), items, paper,
        restaurant: restaurant);
    await Printing.layoutPdf(
        name: 'Bill-${bill.billNo}', onLayout: (_) async => bytes);
  }
}
