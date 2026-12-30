import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/records_service.dart';
import '../services/token_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'token_editor_screen.dart';
import 'parties_screen.dart';

class TokensScreen extends StatefulWidget {
  const TokensScreen({super.key, this.startNew = false});
  final bool startNew;
  @override
  State<TokensScreen> createState() => _TokensScreenState();
}

class _TokensScreenState extends State<TokensScreen> {
  DateTime _day = DateTime.now();
  List<TokenRecord>? _tokens;
  bool _failed = false;
  bool _creating = false;
  @override
  void initState() {
    super.initState();
    _load();
    if (widget.startNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _new();
      });
    }
  }

  Future<void> _load() async {
    try {
      final tokens = await TokenService.instance.list(day: _day);
      if (mounted) {
        setState(() {
          _tokens = tokens;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open(int id) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => TokenEditorScreen(orderId: id)));
    if (mounted) await _load();
  }

  Future<void> _new() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final tables = await DatabaseService.instance.getTables();
      if (!mounted) return;
      final bill = await showDialog<_NewBill>(
          context: context, builder: (_) => _NewTokenDialog(tables: tables));
      if (bill == null) return;
      // A phone number is enough to remember the customer for next time.
      final partyId = bill.phone.isEmpty || bill.name.isEmpty
          ? null
          : await RecordsService.instance.saveParty(PartyKind.customer,
              name: bill.name, phone: bill.phone, address: bill.address);
      final id = await TokenService.instance.create(bill.table, bill.name,
          type: bill.type,
          partyId: partyId,
          phone: bill.phone,
          address: bill.address,
          deliveryCharge: bill.charge);
      if (!mounted) return;
      setState(() => _day = DateTime.now());
      await _open(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Unable to create token. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Tokens'), actions: [
          IconButton(
              tooltip: 'Choose date',
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () async {
                final day = await showDatePicker(
                    context: context,
                    initialDate: _day,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now());
                if (day != null && mounted) {
                  setState(() => _day = day);
                  await _load();
                }
              })
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _creating ? null : _new,
            icon: const Icon(Icons.add),
            label: Text(_creating ? 'Opening…' : 'New token')),
        body: _failed
            ? Center(
                child: FilledButton(
                    onPressed: _load,
                    child: const Text('Retry loading tokens')))
            : _tokens == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          Text(DateFormat('EEEE, dd MMM yyyy').format(_day),
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                              '${_tokens!.length} tokens • Tap to edit or print',
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 16),
                          if (_tokens!.isEmpty)
                            const Padding(
                                padding: EdgeInsets.symmetric(vertical: 64),
                                child: Column(children: [
                                  Icon(Icons.receipt_long_outlined,
                                      size: 56, color: AppColors.textSecondary),
                                  SizedBox(height: 16),
                                  Text('No tokens for this day')
                                ])),
                          ..._tokens!.map((token) => Card(
                              child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  leading:
                                      const Icon(Icons.receipt_long_outlined),
                                  title: Text(token.label,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  subtitle: Text(
                                      '${token.type == OrderType.dineIn ? token.table : token.type.label} • ${token.customer}\n${token.cancelled ? 'Cancelled' : token.closed ? 'Saved • ${token.mode}' : 'Draft'}${token.type == OrderType.delivery ? ' • ${token.deliveryStatus}' : token.editedAt == null ? '' : ' • Updated'}'),
                                  trailing: Text(money(token.total),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  onTap: () => _open(token.id)))),
                        ])),
      );
}

class _NewBill {
  _NewBill(
      this.type, this.table, this.name, this.phone, this.address, this.charge);
  final OrderType type;
  final int table;
  final String name, phone, address;
  final double charge;
}

class _NewTokenDialog extends StatefulWidget {
  const _NewTokenDialog({required this.tables});
  final List<RestaurantTable> tables;
  @override
  State<_NewTokenDialog> createState() => _NewTokenDialogState();
}

class _NewTokenDialogState extends State<_NewTokenDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _charge = TextEditingController();
  OrderType _type = OrderType.takeAway;
  int? _table;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _charge.dispose();
    super.dispose();
  }

  Future<void> _pickCustomer() async {
    final party = await Navigator.push<Party>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                const PartiesScreen(kind: PartyKind.customer, picking: true)));
    if (party == null || !mounted) return;
    setState(() {
      _name.text = party.name;
      _phone.text = party.phone;
      _address.text = party.address;
    });
  }

  void _submit() {
    final charge = double.tryParse(
        _charge.text.trim().isEmpty ? '0' : _charge.text.trim());
    String? error;
    if (_type == OrderType.dineIn && _table == null) {
      error = 'Choose a table.';
    } else if (_type == OrderType.delivery &&
        [_name, _phone, _address].any((c) => c.text.trim().isEmpty)) {
      error = 'Delivery needs name, phone and address.';
    } else if (charge == null || charge < 0) {
      error = 'Enter a valid delivery charge.';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(
        context,
        _NewBill(_type, _table ?? 0, _name.text.trim(), _phone.text.trim(),
            _address.text.trim(), charge!));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('New token'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, children: [
              for (final type in OrderType.values)
                ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() {
                          _type = type;
                          _error = null;
                        }))
            ]),
            const SizedBox(height: 16),
            if (_type == OrderType.dineIn)
              DropdownButtonFormField<int>(
                  initialValue: _table,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Table'),
                  items: widget.tables
                      .map((t) =>
                          DropdownMenuItem(value: t.id, child: Text(t.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _table = v)),
            const SizedBox(height: 12),
            TextField(
                controller: _name,
                maxLength: 80,
                decoration: InputDecoration(
                    labelText: _type == OrderType.delivery
                        ? 'Customer'
                        : 'Customer (optional)',
                    hintText: 'Walk-in',
                    suffixIcon: IconButton(
                        tooltip: 'Choose saved customer',
                        icon: const Icon(Icons.contacts_outlined),
                        onPressed: _pickCustomer))),
            if (_type == OrderType.delivery) ...[
              TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone')),
              const SizedBox(height: 12),
              TextField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Address')),
              const SizedBox(height: 12),
              TextField(
                  controller: _charge,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Delivery charge')),
            ],
            if (_error != null)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error))),
          ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(onPressed: _submit, child: const Text('Continue'))
          ]);
}
