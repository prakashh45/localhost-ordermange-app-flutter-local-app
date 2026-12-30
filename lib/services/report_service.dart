import 'token_service.dart';
import 'database_service.dart';

class SalesReport {
  const SalesReport(
      {required this.start,
      required this.end,
      required this.tokens,
      required this.topItems});
  final DateTime start;
  final DateTime end;
  final List<TokenRecord> tokens;
  final List<Map<String, Object?>> topItems;
  double get total =>
      tokens.fold<int>(0, (sum, token) => sum + (token.total * 100).round()) /
      100;
  double forMode(String mode) =>
      tokens
          .where((t) => t.mode == mode)
          .fold<int>(0, (sum, token) => sum + (token.total * 100).round()) /
      100;
  double forType(OrderType type) =>
      tokens
          .where((t) => t.type == type)
          .fold<int>(0, (sum, token) => sum + (token.total * 100).round()) /
      100;
  Map<DateTime, double> get daily {
    final result = <DateTime, double>{};
    for (var day = start;
        !day.isAfter(end);
        day = DateTime(day.year, day.month, day.day + 1)) {
      result[day] = 0;
    }
    for (final token in tokens) {
      final date = DateTime.parse(token.bill.finalizedAt);
      final day = DateTime(date.year, date.month, date.day);
      result[day] =
          ((result[day] ?? 0) * 100 + (token.total * 100).round()).round() /
              100;
    }
    return result;
  }
}

class ReportService {
  static final instance = ReportService();
  Future<SalesReport> load(DateTime start, DateTime end) async {
    final from = DateTime(start.year, start.month, start.day);
    final through = DateTime(end.year, end.month, end.day);
    final until = DateTime(end.year, end.month, end.day + 1);
    if (through.isBefore(from)) {
      throw const FormatException('Choose a valid date range.');
    }
    final tokens = (await TokenService.instance.list()).where((token) {
      if (!token.closed || token.data['payment_id'] == null) return false;
      final date = DateTime.parse(token.bill.finalizedAt);
      return !date.isBefore(from) && date.isBefore(until);
    }).toList();
    final db = await DatabaseService.instance.db;
    final items = await db.rawQuery('''SELECT COALESCE(s.name,p.name) name,
      COALESCE(s.unit,p.unit) unit, SUM(oi.qty) qty, SUM(oi.qty*oi.price) sales
      FROM order_items oi JOIN products p ON p.id=oi.product_id
      LEFT JOIN order_line_snapshots s ON s.order_item_id=oi.id
      JOIN payments pay ON pay.order_id=oi.order_id
      AND pay.order_id IN (SELECT id FROM orders WHERE status='CLOSED')
      WHERE pay.paid_at>=? AND pay.paid_at<?
      GROUP BY COALESCE(s.name,p.name), COALESCE(s.unit,p.unit)
      ORDER BY sales DESC LIMIT 5''',
        [from.toIso8601String(), until.toIso8601String()]);
    return SalesReport(
        start: from, end: through, tokens: tokens, topItems: items);
  }
}
