import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/records_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/form_dialog.dart';
import 'purchase_screen.dart';

/// Customer or supplier list. With [picking], tapping a row returns it.
class PartiesScreen extends StatefulWidget {
  const PartiesScreen({super.key, required this.kind, this.picking = false});
  final PartyKind kind;
  final bool picking;
  @override
  State<PartiesScreen> createState() => _PartiesScreenState();
}

/// Returns the new or edited record id, or null when cancelled.
Future<int?> editParty(BuildContext context, PartyKind kind,
    [Party? party]) async {
  final values = await showForm(context,
      '${party == null ? 'New' : 'Edit'} ${kind.label.toLowerCase()}', [
    FormItem('Name', initial: party?.name ?? ''),
    FormItem('Phone', initial: party?.phone ?? '', number: true),
    FormItem('Address (optional)', initial: party?.address ?? ''),
  ]);
  if (values == null || !context.mounted) return null;
  try {
    return await RecordsService.instance.saveParty(kind,
        id: party?.id, name: values[0], phone: values[1], address: values[2]);
  } on FormatException catch (error) {
    if (context.mounted) showMessage(context, error);
    return null;
  }
}

class _PartiesScreenState extends State<PartiesScreen> {
  List<Party>? _parties;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final parties =
        await RecordsService.instance.parties(widget.kind, search: _search);
    if (mounted) setState(() => _parties = parties);
  }

  Future<void> _new() async {
    final id = await editParty(context, widget.kind);
    if (id == null || !mounted) return;
    if (widget.picking) {
      final party = await RecordsService.instance.party(id);
      if (mounted) Navigator.pop(context, party);
    } else {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.kind == PartyKind.customer;
    return Scaffold(
        appBar: AppBar(title: Text('${widget.kind.label}s')),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _new,
            icon: const Icon(Icons.person_add_alt),
            label: Text('Add ${widget.kind.label.toLowerCase()}')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              TextField(
                  onChanged: (value) {
                    _search = value;
                    _load();
                  },
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search name or phone')),
              const SizedBox(height: 12),
              if (_parties?.isEmpty == true)
                Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text('No ${widget.kind.label.toLowerCase()}s yet',
                        textAlign: TextAlign.center)),
              for (final party in _parties ?? <Party>[])
                Card(
                    child: ListTile(
                        title: Text(party.name),
                        subtitle: Text(party.phone),
                        trailing: party.balance == 0
                            ? null
                            : Text(
                                '${customer ? 'Due' : 'To pay'}\n${money(party.balance)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.error)),
                        onTap: () async {
                          if (widget.picking) {
                            Navigator.pop(context, party);
                            return;
                          }
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => PartyScreen(
                                      kind: widget.kind, partyId: party.id)));
                          if (mounted) await _load();
                        })),
            ]));
  }
}

class PartyScreen extends StatefulWidget {
  const PartyScreen({super.key, required this.kind, required this.partyId});
  final PartyKind kind;
  final int partyId;
  @override
  State<PartyScreen> createState() => _PartyScreenState();
}

class _PartyScreenState extends State<PartyScreen> {
  Party? _party;
  List<Map<String, Object?>> _history = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final party = await RecordsService.instance.party(widget.partyId);
    final history = await RecordsService.instance.history(widget.partyId);
    if (mounted) {
      setState(() {
        _party = party;
        _history = history;
      });
    }
  }

  Future<void> _pay() async {
    final customer = widget.kind == PartyKind.customer;
    final balance = _party!.balance;
    final values =
        await showForm(context, customer ? 'Receive payment' : 'Pay supplier', [
      FormItem('Amount',
          initial: balance > 0 ? balance.toStringAsFixed(2) : '', number: true),
      const FormItem('Mode (Cash, UPI or Card)', initial: 'Cash'),
    ]);
    if (values == null) return;
    try {
      await RecordsService.instance.addPayment(
          widget.partyId,
          double.tryParse(values[0]) ?? 0,
          values[1].isEmpty ? 'Cash' : values[1]);
      await _load();
    } on FormatException catch (error) {
      if (mounted) showMessage(context, error);
    }
  }

  Future<void> _purchase() async {
    final List<Product> products = await DatabaseService.instance.getProducts();
    if (!mounted) return;
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PurchaseScreen(
                supplierId: widget.partyId, products: products)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final party = _party;
    final customer = widget.kind == PartyKind.customer;
    return Scaffold(
        appBar: AppBar(title: Text(party?.name ?? widget.kind.label), actions: [
          if (party != null)
            IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  await editParty(context, widget.kind, party);
                  if (mounted) await _load();
                })
        ]),
        body: party == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                AppCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      Text([party.phone, party.address]
                          .where((v) => v.isNotEmpty)
                          .join('\n')),
                      const SizedBox(height: 8),
                      Text(customer ? 'Customer owes' : 'You owe'),
                      Text(money(party.balance),
                          style: const TextStyle(
                              fontSize: 28, fontWeight: FontWeight.w800)),
                    ])),
                const SizedBox(height: 12),
                if (!customer)
                  FilledButton.icon(
                      onPressed: _purchase,
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text('New purchase')),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                    onPressed: _pay,
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(customer ? 'Receive payment' : 'Pay supplier')),
                const SizedBox(height: 20),
                const SectionTitle(title: 'History'),
                if (_history.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(24), child: Text('No entries')),
                for (final row in _history)
                  Card(
                      child: ListTile(
                          title: Text([row['type'], row['detail']]
                              .where((v) => '${v ?? ''}'.isNotEmpty)
                              .join(' • ')),
                          subtitle: Text([
                            DateFormat('dd MMM yyyy, hh:mm a')
                                .format(DateTime.parse(row['at'] as String)),
                            row['mode']
                          ].where((v) => '${v ?? ''}'.isNotEmpty).join(' • ')),
                          trailing: Text(money(row['amount'] as num)))),
              ]));
  }
}
