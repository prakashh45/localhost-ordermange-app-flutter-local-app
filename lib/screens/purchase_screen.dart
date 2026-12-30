import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/records_service.dart';
import '../widgets/common.dart';
import '../widgets/form_dialog.dart';
import '../widgets/product_icon.dart';

/// Stock received from a supplier: tap items, enter quantity and price.
class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen(
      {super.key, required this.supplierId, required this.products});
  final int supplierId;
  final List<Product> products;
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  final List<PurchaseLine> _lines = [];
  String _search = '';
  bool _busy = false;

  double get _total =>
      _lines.fold<int>(0, (sum, l) => sum + (l.amount * 100).round()) / 100;

  Future<void> _add(Product product) async {
    final values = await showForm(
        context,
        '${product.name} (${product.unit})',
        [
          const FormItem('Quantity', number: true),
          FormItem('Purchase price per unit',
              initial: product.cost?.toString() ?? '', number: true),
        ],
        action: 'Add');
    if (values == null || !mounted) return;
    final qty = double.tryParse(values[0]);
    final cost = double.tryParse(values[1]);
    if (qty == null || qty <= 0 || cost == null || cost < 0) {
      showMessage(context, 'Enter a valid quantity and price.');
      return;
    }
    setState(() => _lines.add(PurchaseLine(
        productId: product.id, name: product.name, qty: qty, cost: cost)));
  }

  Future<void> _save() async {
    if (_busy) return;
    final values = await showForm(context, 'Total ${money(_total)}', [
      const FormItem('Amount paid now', initial: '0', number: true),
      const FormItem('Mode (Cash, UPI or Card)', initial: 'Cash'),
    ]);
    if (values == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await RecordsService.instance.addPurchase(widget.supplierId, _lines,
          paid: double.tryParse(values[0]) ?? 0,
          mode: values[1].isEmpty ? 'Cash' : values[1]);
      if (mounted) Navigator.pop(context);
    } on FormatException catch (error) {
      if (mounted) {
        showMessage(context, error);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('New purchase')),
      body: Column(children: [
        Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          for (var i = 0; i < _lines.length; i++)
            Card(
                child: ListTile(
                    title: Text(_lines[i].name),
                    subtitle: Text(
                        '${_lines[i].qty} × ${money(_lines[i].cost)} = ${money(_lines[i].amount)}'),
                    trailing: IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _lines.removeAt(i))))),
          TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Find an item')),
          const SizedBox(height: 8),
          if (widget.products.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Add items first in More → Items & stock.')),
          for (final product in widget.products.where(
              (p) => p.name.toLowerCase().contains(_search.toLowerCase())))
            Card(
                child: ListTile(
                    leading: ProductIcon(name: product.name),
                    title: Text(product.name),
                    subtitle: Text(product.unit),
                    onTap: () => _add(product))),
        ])),
        SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _lines.isEmpty || _busy ? null : _save,
                        child: Text('Save purchase • ${money(_total)}'))))),
      ]));
}
