import 'dart:convert';
import '../models/models.dart';
import 'database_service.dart';

enum OrderType {
  dineIn('DINE_IN', 'Dine in'),
  takeAway('TAKE_AWAY', 'Take away'),
  delivery('DELIVERY', 'Delivery');

  const OrderType(this.code, this.label);
  final String code;
  final String label;
}

const paymentModes = ['Cash', 'UPI', 'Card', 'Credit'];
const deliveryStatuses = ['Preparing', 'Out', 'Delivered'];

/// Amounts are worked in paise to avoid rounding drift.
int discountPaise(int items, double value, bool percent) =>
    percent ? (items * value / 100).round() : (value * 100).round();

class TokenRecord {
  TokenRecord(this.data);
  final Map<String, Object?> data;
  int get id => data['id'] as int;
  int get tableId => data['table_id'] as int;
  String get table => data['table_name'] as String;
  String get customer => data['customer_name'] as String;
  bool get closed => data['status'] == 'CLOSED';
  int get revision => (data['revision'] as num).toInt();
  String get mode => data['mode'] as String? ?? 'Cash';
  bool get cancelled => data['status'] == 'CANCELLED';
  OrderType get type =>
      OrderType.values.firstWhere((t) => t.code == data['order_type'],
          orElse: () => OrderType.dineIn);
  int? get partyId => data['party_id'] as int?;
  String get phone => data['phone'] as String? ?? '';
  String get address => data['address'] as String? ?? '';
  double get deliveryCharge =>
      (data['delivery_charge'] as num? ?? 0).toDouble();
  double get discountValue => (data['discount'] as num? ?? 0).toDouble();
  bool get discountPercent => data['discount_percent'] == 1;
  String? get deliveryStatus => data['delivery_status'] as String?;
  double get itemsTotal => (data['items_total'] as num? ?? 0).toDouble();
  double get discount =>
      discountPaise(
          (itemsTotal * 100).round(), discountValue, discountPercent) /
      100;
  double get total {
    final paid = data['paid_amount'] as num?;
    if (paid != null) return paid.toDouble();
    final paise = (itemsTotal * 100).round() -
        (discount * 100).round() +
        (deliveryCharge * 100).round();
    return paise < 0 ? 0 : paise / 100;
  }

  String get createdAt => data['created_at'] as String;
  String? get editedAt => data['edited_at'] as String?;
  String get label {
    if ((data['bill_no'] as String? ?? '').isNotEmpty) {
      return data['bill_no'] as String;
    }
    if (data['sequence'] == null) return 'Draft #$id';
    return 'TT-${(data['token_day'] as String).replaceAll('-', '')}-${data['sequence'].toString().padLeft(3, '0')}';
  }

  Bill get bill => Bill(
      id: (data['payment_id'] as int?) ?? 0,
      orderId: id,
      billNo: label,
      tableName: table,
      customerName: customer,
      createdAt: createdAt,
      finalizedAt: (data['closed_at'] as String?) ?? createdAt,
      total: total,
      paymentMode: mode);
}

class TokenService {
  static final instance = TokenService();
  final _storage = DatabaseService.instance;

  Future<List<TokenRecord>> list({DateTime? day}) async {
    final key = day == null
        ? null
        : '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    return _query(
        key == null
            ? '1=1'
            : "COALESCE(m.token_day,substr(o.created_at,1,10))=?",
        key == null ? [] : [key]);
  }

  Future<TokenRecord> get(int id) async =>
      (await _query('o.id=?', [id])).single;
  Future<List<TokenRecord>> _query(String where, List<Object?> args) async {
    final db = await _storage.db;
    final rows = await db.rawQuery('''SELECT o.*, t.name table_name,
      c.name customer_name, m.token_day, m.sequence, m.edited_at,
      pay.id payment_id, pay.bill_no, pay.mode,
      pay.amount paid_amount, COALESCE(SUM(oi.qty*oi.price),0) items_total,
      i.order_type, i.party_id, i.phone, i.address, i.delivery_charge,
      i.discount, i.discount_percent, i.delivery_status,
      (SELECT COUNT(*) FROM token_edits e WHERE e.order_id=o.id) revision
      FROM orders o JOIN customers c ON c.id=o.customer_id
      LEFT JOIN tables t ON t.id=o.table_id
      LEFT JOIN token_metadata m ON m.order_id=o.id
      LEFT JOIN payments pay ON pay.order_id=o.id
      LEFT JOIN order_info i ON i.order_id=o.id
      LEFT JOIN order_items oi ON oi.order_id=o.id
      WHERE $where GROUP BY o.id ORDER BY o.id DESC''', args);
    return rows
        .map((row) => TokenRecord({
              ...row,
              'table_name': row['table_name'] ??
                  (row['table_id'] == 0
                      ? OrderType.values
                          .firstWhere((t) => t.code == row['order_type'],
                              orElse: () => OrderType.takeAway)
                          .label
                      : 'Archived table')
            }))
        .toList();
  }

  Future<int> create(int tableId, String customer,
      {OrderType type = OrderType.dineIn,
      int? partyId,
      String phone = '',
      String address = '',
      double deliveryCharge = 0}) async {
    if (!deliveryCharge.isFinite || deliveryCharge < 0) {
      throw const FormatException('Enter a valid delivery charge.');
    }
    final customerId = await _storage.createCustomer(
        type == OrderType.dineIn ? tableId : 0,
        customer.trim().isEmpty ? 'Walk-in' : customer.trim());
    final orderId = (await _storage.getDraftOrderId(customerId))!;
    final db = await _storage.db;
    await db.insert('order_info', {
      'order_id': orderId,
      'order_type': type.code,
      'party_id': partyId,
      'phone': phone.trim(),
      'address': address.trim(),
      'delivery_charge': type == OrderType.delivery ? deliveryCharge : 0,
      'delivery_status': type == OrderType.delivery ? 'Preparing' : null,
    });
    return orderId;
  }

  Future<void> setDeliveryStatus(int orderId, String status) async {
    final db = await _storage.db;
    await db.update('order_info', {'delivery_status': status},
        where: 'order_id=?', whereArgs: [orderId]);
  }

  /// Keeps the bill and its number, removes it from sales and returns only the
  /// stock that this bill actually deducted.
  Future<void> cancel(TokenRecord token) async {
    final db = await _storage.db;
    await db.transaction((txn) async {
      final order =
          (await txn.query('orders', where: 'id=?', whereArgs: [token.id]))
              .single;
      if (order['status'] == 'CANCELLED') {
        throw const FormatException('This bill is already cancelled.');
      }
      final now = DateTime.now().toIso8601String();
      final used = await txn
          .rawQuery('''SELECT product_id, -SUM(qty) qty FROM stock_transactions
          WHERE order_id=? GROUP BY product_id''', [token.id]);
      for (final row in used) {
        final qty = (row['qty'] as num).toDouble();
        if (qty == 0) continue;
        await txn.rawUpdate('UPDATE products SET stock=stock+? WHERE id=?',
            [qty, row['product_id']]);
        await txn.insert('stock_transactions', {
          'product_id': row['product_id'],
          'order_id': token.id,
          'type': 'CANCEL',
          'qty': qty,
          'created_at': now
        });
      }
      await txn.insert('token_edits', {
        'order_id': token.id,
        'previous_state': jsonEncode({'order': order}),
        'edited_at': now
      });
      await txn.update('orders', {'status': 'CANCELLED'},
          where: 'id=?', whereArgs: [token.id]);
      await txn.rawInsert(
          'INSERT OR IGNORE INTO order_info(order_id, order_type) VALUES(?, ?)',
          [token.id, token.type.code]);
      await txn.update('order_info', {'cancelled_at': now},
          where: 'order_id=?', whereArgs: [token.id]);
      final open = (await txn.rawQuery(
              "SELECT COUNT(*) n FROM orders WHERE table_id=? AND status='DRAFT'",
              [token.tableId]))
          .single['n'];
      await txn.update('tables', {'status': open == 0 ? 'FREE' : 'OPEN'},
          where: 'id=?', whereArgs: [token.tableId]);
    });
  }

  Future<void> save(TokenRecord token, List<OrderItem> lines, String mode,
      {required bool finalize,
      double? discountValue,
      bool? discountPercent,
      double? deliveryCharge,
      int? partyId}) async {
    final discount = discountValue ?? token.discountValue;
    final percent = discountPercent ?? token.discountPercent;
    final charge = deliveryCharge ?? token.deliveryCharge;
    final customerId = partyId ?? token.partyId;
    if (!discount.isFinite ||
        discount < 0 ||
        (percent && discount > 100) ||
        !charge.isFinite ||
        charge < 0) {
      throw const FormatException('Enter a valid discount and charge.');
    }
    if (mode == 'Credit' && customerId == null) {
      throw const FormatException('Choose a customer for a credit bill.');
    }
    if (!paymentModes.contains(mode)) {
      throw const FormatException('Choose a payment mode.');
    }
    if (lines.isEmpty) throw const FormatException('Add at least one item.');
    for (final line in lines) {
      if (!line.qty.isFinite ||
          line.qty <= 0 ||
          !line.price.isFinite ||
          line.price <= 0) {
        throw const FormatException('Enter valid item quantities and prices.');
      }
    }
    final db = await _storage.db;
    await db.transaction((txn) async {
      final orders =
          await txn.query('orders', where: 'id=?', whereArgs: [token.id]);
      if (orders.isEmpty) {
        throw const FormatException('This token is no longer available.');
      }
      final order = orders.single;
      if (order['status'] == 'CANCELLED') {
        throw const FormatException('A cancelled bill cannot be changed.');
      }
      final revision = (await txn.rawQuery(
              'SELECT COUNT(*) n FROM token_edits WHERE order_id=?',
              [token.id]))
          .single['n'];
      if (revision != token.revision ||
          (order['status'] == 'CLOSED') != token.closed) {
        throw const FormatException(
            'This token changed. Reopen it before editing.');
      }
      final oldLines = await txn.rawQuery(
          '''SELECT oi.*, COALESCE(s.name,p.name) product_name,
        COALESCE(s.unit,p.unit) unit FROM order_items oi JOIN products p ON p.id=oi.product_id
        LEFT JOIN order_line_snapshots s ON s.order_item_id=oi.id WHERE oi.order_id=?''',
          [token.id]);
      final payments = await txn
          .query('payments', where: 'order_id=?', whereArgs: [token.id]);
      final previous = <int, double>{};
      final next = <int, double>{};
      for (final row in oldLines) {
        final id = row['product_id'] as int;
        previous[id] = (previous[id] ?? 0) + (row['qty'] as num).toDouble();
      }
      for (final line in lines) {
        next[line.productId] = (next[line.productId] ?? 0) + line.qty;
      }
      final now = DateTime.now().toIso8601String();
      final paid = token.closed || finalize;
      for (final id in {...previous.keys, ...next.keys}) {
        final products =
            await txn.query('products', where: 'id=?', whereArgs: [id]);
        if (products.isEmpty) {
          throw const FormatException('An item is no longer available.');
        }
        final product = products.single;
        final oldQty = token.closed ? (previous[id] ?? 0) : 0.0;
        final newQty = next[id] ?? 0.0;
        if (product['active'] != 1 && newQty > (previous[id] ?? 0)) {
          throw const FormatException(
              'An item was deactivated. Remove the added quantity.');
        }
        final stock = (product['stock'] as num).toDouble();
        final settings = await txn
            .query('product_settings', where: 'product_id=?', whereArgs: [id]);
        final tracked = settings.isEmpty || settings.single['track_stock'] == 1;
        if (tracked && newQty > stock + oldQty) {
          throw const FormatException(
              'Stock is insufficient for one or more items.');
        }
        if (paid && tracked) {
          final delta = newQty - oldQty;
          if (delta != 0) {
            await txn.rawUpdate(
                'UPDATE products SET stock=stock-? WHERE id=?', [delta, id]);
            await txn.insert('stock_transactions', {
              'product_id': id,
              'order_id': token.id,
              'type': token.closed ? 'TOKEN_EDIT' : 'SALE',
              'qty': -delta,
              'created_at': now
            });
          }
        }
      }
      await txn.insert('token_edits', {
        'order_id': token.id,
        'previous_state': jsonEncode(
            {'order': order, 'items': oldLines, 'payments': payments}),
        'edited_at': now
      });
      // Prior values remain in token_edits for recovery/audit; identity is stable.
      for (final row in oldLines) {
        await txn.delete('order_line_snapshots',
            where: 'order_item_id=?', whereArgs: [row['id']]);
      }
      await txn
          .delete('order_items', where: 'order_id=?', whereArgs: [token.id]);
      for (final line in lines) {
        final id = await txn.insert('order_items', {
          'order_id': token.id,
          'product_id': line.productId,
          'qty': line.qty,
          'price': line.price
        });
        await txn.insert('order_line_snapshots',
            {'order_item_id': id, 'name': line.productName, 'unit': line.unit});
      }
      final items =
          lines.fold<int>(0, (sum, line) => sum + (line.amount * 100).round());
      final off = discountPaise(items, discount, percent);
      if (off > items) {
        throw const FormatException('Discount is more than the bill amount.');
      }
      final total = (items - off + (charge * 100).round()) / 100;
      await txn.rawInsert(
          'INSERT OR IGNORE INTO order_info(order_id, order_type) VALUES(?, ?)',
          [token.id, token.type.code]);
      await txn.update(
          'order_info',
          {
            'discount': discount,
            'discount_percent': percent ? 1 : 0,
            'delivery_charge': charge,
            'party_id': customerId,
          },
          where: 'order_id=?',
          whereArgs: [token.id]);
      if (token.closed) {
        await txn.update('payments', {'amount': total, 'mode': mode},
            where: 'order_id=?', whereArgs: [token.id]);
      } else if (finalize) {
        await txn.update('orders', {'status': 'CLOSED', 'closed_at': now},
            where: 'id=?', whereArgs: [token.id]);
        await txn.insert('payments', {
          'order_id': token.id,
          'bill_no': token.label,
          'mode': mode,
          'amount': total,
          'paid_at': now
        });
      }
      await txn.update('token_metadata', {'edited_at': now},
          where: 'order_id=?', whereArgs: [token.id]);
      final open = (await txn.rawQuery(
              "SELECT COUNT(*) n FROM orders WHERE table_id=? AND status='DRAFT'",
              [token.tableId]))
          .single['n'];
      await txn.update('tables', {'status': open == 0 ? 'FREE' : 'OPEN'},
          where: 'id=?', whereArgs: [token.tableId]);
    });
  }
}
