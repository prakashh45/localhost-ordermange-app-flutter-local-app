import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/token_pdf_service.dart';
import '../services/token_service.dart';
import '../services/document_save_service.dart';

class TokenPreviewScreen extends StatefulWidget {
  const TokenPreviewScreen(
      {super.key, required this.token, required this.items});
  final TokenRecord token;
  final List<OrderItem> items;
  @override
  State<TokenPreviewScreen> createState() => _TokenPreviewScreenState();
}

class _TokenPreviewScreenState extends State<TokenPreviewScreen> {
  ReceiptPaper? _paper;
  bool _loading = true;
  bool _saving = false;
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
          .where((p) => rows.isNotEmpty && p.name == rows.single['value']);
      if (mounted) {
        setState(() {
          _paper = matches.isEmpty ? null : matches.first;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _choose(ReceiptPaper? paper) async {
    if (paper == null) return;
    setState(() => _paper = paper);
    try {
      final db = await DatabaseService.instance.db;
      await db.insert(
          'app_settings', {'key': 'receipt_paper', 'value': paper.name},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {
      _message(
          'Paper choice applies to this preview. Unable to save the preference.');
    }
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _save() async {
    if (_paper == null || _saving) return;
    setState(() => _saving = true);
    try {
      final bytes =
          await TokenPdfService.token(widget.token, widget.items, _paper!);
      final path = await DocumentSaveService.savePdf(
          title: 'Save token PDF',
          filename: '${widget.token.label}.pdf',
          bytes: bytes);
      if (path != null) _message('PDF saved.');
    } catch (_) {
      _message('Unable to save PDF. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Token preview')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: DropdownButtonFormField<ReceiptPaper>(
                        key: ValueKey(_paper),
                        initialValue: _paper,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Printer paper size',
                            helperText:
                                'Select the width printed on your EZO paper roll.'),
                        items: ReceiptPaper.values
                            .map((paper) => DropdownMenuItem(
                                value: paper, child: Text(paper.label)))
                            .toList(),
                        onChanged: _saving ? null : _choose)),
                if (_paper == null)
                  const Expanded(
                      child: Center(
                          child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                  'Choose your printer paper size to preview, print or save this token.'))))
                else
                  Expanded(
                      child: PdfPreview(
                          key: ValueKey(_paper),
                          build: (_) => TokenPdfService.token(
                              widget.token, widget.items, _paper!),
                          canChangePageFormat: false,
                          canChangeOrientation: false,
                          allowPrinting: true,
                          allowSharing: true,
                          pdfFileName: '${widget.token.label}.pdf')),
                SafeArea(
                    top: false,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: FilledButton.icon(
                            onPressed: _paper == null || _saving ? null : _save,
                            icon: const Icon(Icons.save_alt),
                            label: Text(
                                _saving ? 'Saving…' : 'Save PDF to device')))),
              ]),
      );
}
