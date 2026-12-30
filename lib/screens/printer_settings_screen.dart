import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../services/database_service.dart';
import '../services/token_pdf_service.dart';

class PrinterSettingsScreen extends StatefulWidget {
  const PrinterSettingsScreen({super.key});
  @override
  State<PrinterSettingsScreen> createState() => _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends State<PrinterSettingsScreen> {
  ReceiptPaper? _paper;
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final db = await DatabaseService.instance.db;
      final rows = await db
          .query('app_settings', where: 'key=?', whereArgs: ['receipt_paper']);
      final matches = ReceiptPaper.values
          .where((p) => rows.isNotEmpty && rows.single['value'] == p.name);
      if (mounted) {
        setState(() {
          _paper = matches.isEmpty ? null : matches.first;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to read printer preferences.';
        });
      }
    }
  }

  Future<void> _save(ReceiptPaper? paper) async {
    if (paper == null) return;
    setState(() => _loading = true);
    try {
      final db = await DatabaseService.instance.db;
      await db.insert(
          'app_settings', {'key': 'receipt_paper', 'value': paper.name},
          conflictAlgorithm: ConflictAlgorithm.replace);
      if (mounted) {
        setState(() {
          _paper = paper;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Unable to save printer preferences. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Printer settings')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text(
            'Use the actual width of your EZO paper roll. Check the roll packaging or printer model; no paper size has been assumed.'),
        const SizedBox(height: 24),
        if (_loading)
          const LinearProgressIndicator()
        else
          DropdownButtonFormField<ReceiptPaper>(
              key: ValueKey(_paper),
              initialValue: _paper,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Paper size'),
              items: ReceiptPaper.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                  .toList(),
              onChanged: _save),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(top: 16), child: Text(_error!)),
        const SizedBox(height: 24),
        const Text(
            'Printing uses the Android print dialog. Install or enable the print service supported by your EZO model. PDF export and sharing work without a connected printer. Direct Bluetooth/ESC-POS support needs the exact printer model.'),
      ]));
}
