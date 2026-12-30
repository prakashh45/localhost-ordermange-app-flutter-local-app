import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/records_service.dart';
import '../services/token_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/form_dialog.dart';
import '../widgets/product_icon.dart';
import 'token_preview_screen.dart';
import 'menu_screen.dart' show ProductDialog;
import 'parties_screen.dart';

class TokenEditorScreen extends StatefulWidget {
  const TokenEditorScreen({super.key, required this.orderId});
  final int orderId;
  @override
  State<TokenEditorScreen> createState() => _TokenEditorScreenState();
}

class _TokenEditorScreenState extends State<TokenEditorScreen> {
  TokenRecord? _token;
  List<OrderItem> _lines = [];
  List<Product> _products = [];
  List<Category> _categories = [];
  final _search = TextEditingController();
  String _query = '';
  int? _category;
  String _mode = 'Cash';
  double _discount = 0;
  bool _percent = false;
  double _charge = 0;
  int? _partyId;
  String? _partyName;
  bool _busy = false;
  bool _dirty = false;
  String? _error;
  String? _notice;
  int get _itemsPaise =>
      _lines.fold<int>(0, (sum, line) => sum + (line.amount * 100).round());
  int get _discountPaise => discountPaise(_itemsPaise, _discount, _percent);
  double get _total {
    final paise = _itemsPaise - _discountPaise + (_charge * 100).round();
    return paise < 0 ? 0 : paise / 100;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final token = await TokenService.instance.get(widget.orderId);
      final lines =
          await DatabaseService.instance.getOrderItems(widget.orderId);
      final products = await DatabaseService.instance.getProducts();
      final categories = await DatabaseService.instance.getCategories();
      if (mounted) {
        setState(() {
          _token = token;
          _lines = lines;
          _products = products;
          _categories = categories;
          _mode = token.mode;
          _discount = token.discountValue;
          _percent = token.discountPercent;
          _charge = token.deliveryCharge;
          _partyId = token.partyId;
          _partyName = token.partyId == null ? null : token.customer;
          _error = null;
          _dirty = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Unable to open this token. Please go back and retry.');
      }
    }
  }

  void _change(int index, double delta) {
    setState(() {
      final line = _lines[index];
      final qty = line.qty + delta;
      if (qty <= 0) {
        _lines.removeAt(index);
      } else {
        _lines[index] = OrderItem(
            id: line.id,
            productId: line.productId,
            productName: line.productName,
            unit: line.unit,
            price: line.price,
            qty: qty);
      }
      _dirty = true;
    });
  }

  void _add(Product product) {
    final index = _lines.indexWhere((line) =>
        line.productId == product.id &&
        line.price == product.price &&
        line.productName == product.name &&
        line.unit == product.unit);
    if (index >= 0) {
      _change(index, 1);
      return;
    }
    setState(() {
      _lines.add(OrderItem(
          id: 0,
          productId: product.id,
          productName: product.name,
          unit: product.unit,
          price: product.price,
          qty: 1));
      _dirty = true;
    });
  }

  Future<void> _addListing() async {
    if (_busy) return;
    final added = await showDialog<bool>(
        context: context,
        builder: (_) =>
            ProductDialog(categories: _categories, initialUnit: 'Plate'));
    if (added != true || !mounted) return;
    try {
      final products = await DatabaseService.instance.getProducts();
      if (!mounted) return;
      _search.clear();
      setState(() {
        _products = products;
        _query = '';
        _category = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Your item was saved. Reopen the token to refresh the item list.');
      }
    }
  }

  Future<void> _save(bool finalize) async {
    if (_busy || _token == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await TokenService.instance.save(_token!, _lines, _mode,
          finalize: finalize,
          discountValue: _discount,
          discountPercent: _percent,
          deliveryCharge: _charge,
          partyId: _partyId);
      await _load();
      if (!mounted) return;
      setState(() => _notice = 'Token saved');
      if (_token!.closed) {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => TokenPreviewScreen(
                    token: _token!, items: List.of(_lines))));
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Could not save your token. Reopen it and try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editDiscount() async {
    final values = await showForm(context, 'Discount', [
      FormItem('Amount, or percent like 10%',
          initial: _discount == 0 ? '' : '$_discount${_percent ? '%' : ''}'),
    ]);
    if (values == null || !mounted) return;
    final text = values[0];
    final percent = text.endsWith('%');
    final value =
        text.isEmpty ? 0.0 : double.tryParse(text.replaceAll('%', '').trim());
    if (value == null || value < 0 || (percent && value > 100)) {
      showMessage(context, 'Enter a valid discount.');
      return;
    }
    setState(() {
      _discount = value;
      _percent = percent;
      _dirty = true;
    });
  }

  Future<void> _editCharge() async {
    final values = await showForm(context, 'Delivery charge',
        [FormItem('Amount', initial: '$_charge', number: true)]);
    if (values == null || !mounted) return;
    final value = double.tryParse(values[0]);
    if (value == null || value < 0) {
      showMessage(context, 'Enter a valid delivery charge.');
      return;
    }
    setState(() {
      _charge = value;
      _dirty = true;
    });
  }

  Future<void> _pickCustomer() async {
    final party = await Navigator.push<Party>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                const PartiesScreen(kind: PartyKind.customer, picking: true)));
    if (party == null || !mounted) return;
    setState(() {
      _partyId = party.id;
      _partyName = party.name;
      _dirty = true;
    });
  }

  Future<void> _chooseMode(String mode) async {
    setState(() {
      _mode = mode;
      _dirty = true;
    });
    if (mode == 'Credit' && _partyId == null) await _pickCustomer();
  }

  Future<void> _cancelBill() async {
    final sure = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Cancel this bill?'),
                content: const Text(
                    'It keeps its number, leaves sales and returns its stock. This cannot be undone.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep bill')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Cancel bill'))
                ]));
    if (sure != true || !mounted) return;
    try {
      await TokenService.instance.cancel(_token!);
      await _load();
    } on FormatException catch (error) {
      if (mounted) showMessage(context, error);
    }
  }

  Future<void> _setDeliveryStatus(String status) async {
    await TokenService.instance.setDeliveryStatus(widget.orderId, status);
    final token = await TokenService.instance.get(widget.orderId);
    if (mounted) setState(() => _token = token);
  }

  Future<void> _back() async {
    if (_busy) return;
    if (_dirty) {
      final discard = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: const Text('Leave without saving?'),
                  content: const Text(
                      'Your last saved token will be kept. Unsaved changes will be discarded.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Keep editing')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Leave'))
                  ]));
      if (discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final products = _products
        .where((p) =>
            (_category == null || p.categoryId == _category) &&
            p.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return PopScope(
        canPop: !_busy && !_dirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          appBar: AppBar(title: Text(_token?.label ?? 'Token'), actions: [
            if (_token?.closed == true && !_dirty)
              IconButton(
                  tooltip: 'View token',
                  icon: const Icon(Icons.receipt_long_outlined),
                  onPressed: _busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => TokenPreviewScreen(
                                  token: _token!, items: _lines)))),
            if (_token != null && !_token!.cancelled && !_dirty)
              IconButton(
                  tooltip: 'Cancel bill',
                  icon: const Icon(Icons.cancel_outlined),
                  onPressed: _busy ? null : _cancelBill),
          ]),
          body: _token == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : Text(_error!))
              : Column(children: [
                  Expanded(
                      child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                        if (_notice != null)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(_notice!,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.dark))),
                        Text(
                            '${_token!.type == OrderType.dineIn ? _token!.table : _token!.type.label} • ${_token!.customer}',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(_token!.cancelled
                            ? 'This bill is cancelled and cannot be changed.'
                            : _token!.closed
                                ? 'Edit this saved token. Its number stays the same.'
                                : 'Add items, then save a draft or complete the token.'),
                        if (_token!.type == OrderType.delivery) ...[
                          Text('${_token!.phone}\n${_token!.address}'),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, children: [
                            for (final status in deliveryStatuses)
                              ChoiceChip(
                                  label: Text(status),
                                  selected: _token!.deliveryStatus == status,
                                  onSelected: _token!.cancelled
                                      ? null
                                      : (_) => _setDeliveryStatus(status))
                          ]),
                        ],
                        const SizedBox(height: 16),
                        if (_lines.isEmpty)
                          const Card(
                              child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                      'Choose items below to get started.'))),
                        ..._lines.asMap().entries.map((entry) {
                          final line = entry.value;
                          return Card(
                              child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            '${line.productName} (${line.unit})',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        Row(children: [
                                          Expanded(
                                              child: Text(money(line.price))),
                                          IconButton(
                                              tooltip: 'Decrease quantity',
                                              onPressed: _busy
                                                  ? null
                                                  : () =>
                                                      _change(entry.key, -1),
                                              icon: const Icon(
                                                  Icons.remove_circle_outline)),
                                          Text(line.qty % 1 == 0
                                              ? '${line.qty.toInt()}'
                                              : '${line.qty}'),
                                          IconButton(
                                              tooltip: 'Increase quantity',
                                              onPressed: _busy
                                                  ? null
                                                  : () => _change(entry.key, 1),
                                              icon: const Icon(
                                                  Icons.add_circle_outline)),
                                          Flexible(
                                              child: Text(money(line.amount),
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700))),
                                        ]),
                                      ])));
                        }),
                        const SizedBox(height: 24),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                                onPressed: _busy ? null : _addListing,
                                icon: const Icon(Icons.add),
                                label: const Text('Add food listing'))),
                        const SizedBox(height: 12),
                        TextField(
                            controller: _search,
                            enabled: !_busy,
                            onChanged: (q) => setState(() => _query = q),
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search),
                                hintText: 'Find an item')),
                        const SizedBox(height: 12),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          ChoiceChip(
                              label: const Text('All'),
                              selected: _category == null,
                              onSelected: _busy
                                  ? null
                                  : (_) => setState(() => _category = null)),
                          ..._categories.map((c) => ChoiceChip(
                              label: Text(c.name),
                              selected: _category == c.id,
                              onSelected: _busy
                                  ? null
                                  : (_) => setState(() => _category = c.id)))
                        ]),
                        const SizedBox(height: 12),
                        ...products.map((p) => Card(
                            child: ListTile(
                                leading: ProductIcon(name: p.name),
                                title: Text(p.name),
                                subtitle: Text('${p.unit} • ${money(p.price)}'),
                                trailing: IconButton(
                                    tooltip: 'Add item',
                                    onPressed: _busy ? null : () => _add(p),
                                    icon: const Icon(
                                        Icons.add_circle_outline))))),
                        if (products.isEmpty)
                          const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                  'No matching items. Tap Add food listing to create one.')),
                      ])),
                  if (!_token!.cancelled)
                    SafeArea(
                        top: false,
                        child: Container(
                            color: AppColors.surface,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_error != null)
                                    Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8),
                                        child: Text(_error!,
                                            style: const TextStyle(
                                                color: AppColors.error))),
                                  Wrap(spacing: 8, children: [
                                    TextButton(
                                        onPressed: _busy ? null : _editDiscount,
                                        child: Text(_discount == 0
                                            ? 'Add discount'
                                            : 'Discount -${money(_discountPaise / 100)}')),
                                    if (_token!.type == OrderType.delivery)
                                      TextButton(
                                          onPressed: _busy ? null : _editCharge,
                                          child: Text(
                                              'Delivery +${money(_charge)}')),
                                    if (_mode == 'Credit')
                                      TextButton(
                                          onPressed:
                                              _busy ? null : _pickCustomer,
                                          child: Text(
                                              _partyName ?? 'Choose customer')),
                                  ]),
                                  Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Total',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        Flexible(
                                            child: Text(money(_total),
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 24)))
                                      ]),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                      initialValue: _mode,
                                      decoration: const InputDecoration(
                                          labelText: 'Payment mode'),
                                      items: paymentModes
                                          .map((mode) => DropdownMenuItem(
                                              value: mode, child: Text(mode)))
                                          .toList(),
                                      onChanged: _busy
                                          ? null
                                          : (mode) => _chooseMode(mode!)),
                                  const SizedBox(height: 12),
                                  Wrap(spacing: 12, runSpacing: 8, children: [
                                    if (!_token!.closed)
                                      OutlinedButton(
                                          onPressed: _busy || _lines.isEmpty
                                              ? null
                                              : () => _save(false),
                                          child: const Text('Save draft')),
                                    FilledButton.icon(
                                        onPressed: _busy || _lines.isEmpty
                                            ? null
                                            : () => _save(true),
                                        icon: const Icon(Icons.check),
                                        label: Text(
                                            _busy ? 'Saving…' : 'Save token')),
                                  ]),
                                ]))),
                ]),
        ));
  }
}
