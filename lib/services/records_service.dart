import 'package:sqflite/sqflite.dart';
import 'database_service.dart';

enum PartyKind {
  customer('CUSTOMER', 'Customer'),
  supplier('SUPPLIER', 'Supplier');

  const PartyKind(this.code, this.label);
  final String code;
  final String label;
}

/// A customer or supplier. [balance] is what a customer owes the business,
/// or what the business owes a supplier.
class Party {
  Party(this.data);
  final Map<String, Object?> data;
  int get id => data['id'] as int;
  String get name => data['name'] as String;
  String get phone => data['phone'] as String? ?? '';
  String get address => data['address'] as String? ?? '';
  double get balance => (data['balance'] as num? ?? 0).toDouble();
}

class PurchaseLine {
  PurchaseLine(
      {required this.productId,
      required this.name,
      required this.qty,
      required this.cost});
  final int productId;
  final String name;
  final double qty;
  final double cost;
  double get amount => qty * cost;
}

/// Customers, suppliers, purchases, payments and stock corrections.
class RecordsService {
  static final instance = RecordsService();
  final _storage = DatabaseService.instance;

  static const _balanceSql = '''
    CASE p.kind WHEN 'CUSTOMER' THEN
      COALESCE((SELECT SUM(pay.amount) FROM order_info i
        JOIN orders o ON o.id=i.order_id AND o.status='CLOSED'
        JOIN payments pay ON pay.order_id=o.id AND pay.mode='Credit'
        WHERE i.party_id=p.id),0)
    ELSE
      COALESCE((SELECT SUM(total) FROM purchases WHERE party_id=p.id),0)
    END
    - COALESCE((SELECT SUM(amount) FROM party_payments WHERE party_id=p.id),0)''';

  Future<List<Party>> parties(PartyKind kind, {String search = ''}) async {
    final db = await _storage.db;
    final like = '%${search.trim()}%';
    final rows = await db
        .rawQuery('''SELECT p.*, ROUND($_balanceSql, 2) balance FROM parties p
        WHERE p.kind=? AND (p.name LIKE ? OR p.phone LIKE ?)
        ORDER BY p.name COLLATE NOCASE''', [kind.code, like, like]);
    return rows.map(Party.new).toList();
  }

  Future<Party> party(int id) async {
    final db = await _storage.db;
    final rows = await db.rawQuery(
        'SELECT p.*, ROUND($_balanceSql, 2) balance FROM parties p WHERE p.id=?',
        [id]);
    return Party(rows.single);
  }

  /// Creates a record, or updates it when [id] is given. A matching phone
  /// number of the same kind reuses the existing record.
  Future<int> saveParty(PartyKind kind,
      {int? id,
      required String name,
      String phone = '',
      String address = ''}) async {
    final clean = name.trim();
    if (clean.isEmpty) {
      throw FormatException('${kind.label} name is required.');
    }
    final db = await _storage.db;
    final values = {
      'kind': kind.code,
      'name': clean,
      'phone': phone.trim(),
      'address': address.trim(),
    };
    var target = id;
    if (target == null && phone.trim().isNotEmpty) {
      final same = await db.query('parties',
          where: 'kind=? AND phone=?', whereArgs: [kind.code, phone.trim()]);
      if (same.isNotEmpty) target = same.first['id'] as int;
    }
    if (target == null) {
      return db.insert('parties',
          {...values, 'created_at': DateTime.now().toIso8601String()});
    }
    if (address.trim().isEmpty) values.remove('address');
    await db.update('parties', values, where: 'id=?', whereArgs: [target]);
    return target;
  }

  /// Money received from a customer or paid to a supplier.
  Future<void> addPayment(int partyId, double amount, String mode) async {
    if (!amount.isFinite || amount <= 0) {
      throw const FormatException('Enter an amount greater than zero.');
    }
    final db = await _storage.db;
    await db.insert('party_payments', {
      'party_id': partyId,
      'amount': amount,
      'mode': mode,
      'paid_at': DateTime.now().toIso8601String(),
    });
  }

  /// Bills, purchases and payments of one party, newest first.
  Future<List<Map<String, Object?>>> history(int partyId) async {
    final db = await _storage.db;
    return db.rawQuery('''
      SELECT 'Bill' type, pay.bill_no detail, pay.mode mode, pay.amount amount,
        pay.paid_at at FROM order_info i
        JOIN orders o ON o.id=i.order_id AND o.status='CLOSED'
        JOIN payments pay ON pay.order_id=o.id WHERE i.party_id=?
      UNION ALL
      SELECT 'Purchase', (SELECT GROUP_CONCAT(pr.name, ', ') FROM purchase_items pi
          JOIN products pr ON pr.id=pi.product_id WHERE pi.purchase_id=pu.id),
        '', pu.total, pu.created_at FROM purchases pu WHERE pu.party_id=?
      UNION ALL
      SELECT 'Payment', '', mode, amount, paid_at FROM party_payments
        WHERE party_id=?
      ORDER BY at DESC''', [partyId, partyId, partyId]);
  }

  /// Records a purchase, adds its stock and remembers the latest cost price.
  Future<void> addPurchase(int supplierId, List<PurchaseLine> lines,
      {double paid = 0, String mode = 'Cash'}) async {
    if (lines.isEmpty) throw const FormatException('Add at least one item.');
    if (lines.any((l) =>
        !l.qty.isFinite || l.qty <= 0 || !l.cost.isFinite || l.cost < 0)) {
      throw const FormatException('Enter valid quantities and prices.');
    }
    final total =
        lines.fold<int>(0, (sum, l) => sum + (l.amount * 100).round()) / 100;
    if (!paid.isFinite || paid < 0 || paid > total) {
      throw const FormatException('Paid amount cannot exceed the total.');
    }
    final db = await _storage.db;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final purchaseId = await txn.insert('purchases',
          {'party_id': supplierId, 'total': total, 'created_at': now});
      for (final line in lines) {
        await txn.insert('purchase_items', {
          'purchase_id': purchaseId,
          'product_id': line.productId,
          'qty': line.qty,
          'cost': line.cost,
        });
        await txn.rawUpdate('UPDATE products SET stock=stock+? WHERE id=?',
            [line.qty, line.productId]);
        await txn.insert('stock_transactions', {
          'product_id': line.productId,
          'type': 'PURCHASE',
          'qty': line.qty,
          'created_at': now,
        });
        await saveItemSettings(txn, line.productId, cost: line.cost);
      }
      if (paid > 0) {
        await txn.insert('party_payments', {
          'party_id': supplierId,
          'amount': paid,
          'mode': mode,
          'paid_at': now,
        });
      }
    });
  }

  /// Corrects stock for damage, wastage or a count difference.
  Future<void> adjustStock(int productId, double delta, String reason) async {
    if (!delta.isFinite || delta == 0) {
      throw const FormatException('Enter a quantity other than zero.');
    }
    if (reason.trim().isEmpty) {
      throw const FormatException('Enter a reason.');
    }
    final db = await _storage.db;
    await db.transaction((txn) async {
      final changed = await txn.rawUpdate(
          'UPDATE products SET stock=stock+? WHERE id=? AND stock+?>=0',
          [delta, productId, delta]);
      if (changed != 1) {
        throw const FormatException('Stock cannot go below zero.');
      }
      await txn.insert('stock_transactions', {
        'product_id': productId,
        'type': 'ADJUST: ${reason.trim()}',
        'qty': delta,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  /// Keeps the other setting when only one of the two changes.
  Future<void> saveItemSettings(DatabaseExecutor db, int productId,
      {bool? trackStock, double? cost}) async {
    final rows = await db.query('product_settings',
        where: 'product_id=?', whereArgs: [productId]);
    final old = rows.isEmpty ? null : rows.single;
    await db.insert(
        'product_settings',
        {
          'product_id': productId,
          'track_stock': trackStock == null
              ? (old?['track_stock'] ?? 1)
              : (trackStock ? 1 : 0),
          'cost': cost ?? old?['cost'],
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Amounts owed, stock value and profit estimate for the reports screen.
  Future<Map<String, double>> summary(DateTime from, DateTime until) async {
    final db = await _storage.db;
    Future<double> number(String sql, [List<Object?>? args]) async =>
        ((await db.rawQuery(sql, args)).single.values.single as num? ?? 0)
            .toDouble();
    Future<double> owed(PartyKind kind) async => (await parties(kind))
        .fold<double>(0, (sum, p) => sum + (p.balance > 0 ? p.balance : 0));
    return {
      'customerDue': await owed(PartyKind.customer),
      'supplierDue': await owed(PartyKind.supplier),
      'stockValue': await number('''SELECT SUM(p.stock*s.cost) FROM products p
          JOIN product_settings s ON s.product_id=p.id
          WHERE p.active=1 AND s.track_stock=1 AND s.cost IS NOT NULL'''),
      'profit': await number(
          '''SELECT SUM(oi.qty*(oi.price-s.cost)) FROM order_items oi
          JOIN product_settings s ON s.product_id=oi.product_id
          JOIN orders o ON o.id=oi.order_id AND o.status='CLOSED'
          JOIN payments pay ON pay.order_id=o.id
          WHERE s.cost IS NOT NULL AND pay.paid_at>=? AND pay.paid_at<?''',
          [from.toIso8601String(), until.toIso8601String()]),
      'lowStock': await number('''SELECT COUNT(*) FROM products p
          LEFT JOIN product_settings s ON s.product_id=p.id
          WHERE p.active=1 AND COALESCE(s.track_stock,1)=1
          AND p.stock<=p.low_stock_at'''),
    };
  }
}
