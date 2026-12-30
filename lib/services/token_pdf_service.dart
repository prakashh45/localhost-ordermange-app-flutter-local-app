import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/models.dart';
import 'business_service.dart';
import 'token_service.dart';

enum ReceiptPaper {
  thermal58('58 mm', 58),
  thermal80('80 mm', 80),
  a4('A4', 210);

  const ReceiptPaper(this.label, this.width);
  final String label;
  final double width;
}

class TokenPdfService {
  static Future<Uint8List> _greyLogo(Uint8List source) async {
    final codec = await ui.instantiateImageCodec(source);
    final original = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImage(
        original,
        ui.Offset.zero,
        ui.Paint()
          ..colorFilter = const ui.ColorFilter.matrix([
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]));
    final picture = recorder.endRecording();
    final image = await picture.toImage(original.width, original.height);
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
      original.dispose();
      codec.dispose();
    }
  }

  static String _money(num value) =>
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2)
          .format(value);

  static Future<Uint8List> token(
      TokenRecord token, List<OrderItem> items, ReceiptPaper paper,
      {String? restaurant}) async {
    final profile = BusinessService.instance.profile.value;
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter.ttf'));
    final logo =
        profile == null ? null : pw.MemoryImage(await _greyLogo(profile.logo));
    final document = pw.Document();
    final small = paper != ReceiptPaper.a4;
    final width = paper.width * PdfPageFormat.mm;
    final compact = small && items.length <= 20;
    final theme = pw.PageTheme(
      pageFormat: PdfPageFormat(
          width, compact ? double.infinity : 297 * PdfPageFormat.mm),
      margin: pw.EdgeInsets.all((small ? 4 : 12) * PdfPageFormat.mm),
      theme: pw.ThemeData.withFont(base: font, bold: font),
      buildBackground: logo == null
          ? null
          : (_) => pw.Align(
              alignment: pw.Alignment.topCenter,
              child: pw.Padding(
                  padding: pw.EdgeInsets.only(top: 24 * PdfPageFormat.mm),
                  child: pw.Opacity(
                      opacity: .08,
                      child: pw.Image(logo, width: width * .65)))),
    );
    pw.Widget footer(pw.Context _) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8),
        child: pw.Center(
            child: pw.Text('Built by Prakash Patil',
                style: const pw.TextStyle(fontSize: 8))));
    List<pw.Widget> content(pw.Context _) => [
          if (logo != null)
            pw.Center(child: pw.Image(logo, width: 42, height: 42)),
          pw.Center(
              child: pw.Text(profile?.name ?? restaurant ?? 'Tap Tally',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: small ? 14 : 22))),
          pw.SizedBox(height: 8),
          pw.Text(token.label, style: const pw.TextStyle(fontSize: 11)),
          pw.Text(
              DateFormat('dd MMM yyyy, hh:mm a')
                  .format(DateTime.parse(token.createdAt)),
              style: const pw.TextStyle(fontSize: 9)),
          pw.Text(
              '${token.type == OrderType.dineIn ? token.table : token.type.label} • ${token.customer}',
              style: const pw.TextStyle(fontSize: 9)),
          if (token.type == OrderType.delivery)
            pw.Text('${token.phone}\n${token.address}',
                style: const pw.TextStyle(fontSize: 9)),
          if (token.cancelled)
            pw.Text('CANCELLED', style: const pw.TextStyle(fontSize: 12)),
          if (token.editedAt != null)
            pw.Text(
                'Updated: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(token.editedAt!))}',
                style: const pw.TextStyle(fontSize: 8)),
          pw.Divider(),
          ...items.map((line) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('${line.productName} (${line.unit})',
                        style: const pw.TextStyle(fontSize: 10)),
                    pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                              child: pw.Text(
                                  '${line.qty % 1 == 0 ? line.qty.toInt() : line.qty} × ${_money(line.price)}',
                                  style: const pw.TextStyle(fontSize: 9))),
                          pw.Text(_money(line.amount),
                              style: const pw.TextStyle(fontSize: 10)),
                        ]),
                  ]))),
          pw.Divider(),
          if (token.discount > 0)
            pw.Text('Discount: -${_money(token.discount)}',
                style: const pw.TextStyle(fontSize: 10)),
          if (token.deliveryCharge > 0)
            pw.Text('Delivery: ${_money(token.deliveryCharge)}',
                style: const pw.TextStyle(fontSize: 10)),
          pw.Text('Total: ${_money(token.total)}',
              style: const pw.TextStyle(fontSize: 14)),
          pw.SizedBox(height: 8),
          pw.Text(token.closed ? 'Payment mode: ${token.mode}' : 'Draft',
              style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 16),
          pw.Center(
              child: pw.Text('Thank you for visiting!',
                  style: const pw.TextStyle(fontSize: 9))),
        ];
    if (compact) {
      document.addPage(pw.Page(
          pageTheme: theme,
          build: (context) => pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    ...content(context),
                    pw.SizedBox(height: 16),
                    footer(context)
                  ])));
    } else {
      document.addPage(pw.MultiPage(
          maxPages: 200, pageTheme: theme, footer: footer, build: content));
    }
    return document.save();
  }

  static Future<Uint8List> review(
      DateTime start, DateTime end, List<TokenRecord> tokens) async {
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Inter.ttf'));
    final doc = pw.Document();
    final total = tokens.fold<double>(0, (sum, token) => sum + token.total);
    doc.addPage(pw.MultiPage(
        maxPages: 200,
        theme: pw.ThemeData.withFont(base: font, bold: font),
        footer: (_) => pw.Center(
            child: pw.Text('Built by Prakash Patil',
                style: const pw.TextStyle(fontSize: 9))),
        build: (_) => [
              pw.Text(
                  BusinessService.instance.profile.value?.name ?? 'Tap Tally',
                  style: const pw.TextStyle(fontSize: 22)),
              pw.Text(
                  'Daily review • ${DateFormat('dd MMM yyyy').format(start)} — ${DateFormat('dd MMM yyyy').format(end)}'),
              pw.SizedBox(height: 16),
              pw.Text('${tokens.length} saved tokens • Total ${_money(total)}'),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                  headers: ['Token', 'Date', 'Mode', 'Total'],
                  data: tokens
                      .map((token) => [
                            token.label,
                            DateFormat('dd/MM/yyyy HH:mm')
                                .format(DateTime.parse(token.bill.finalizedAt)),
                            token.mode,
                            _money(token.total)
                          ])
                      .toList()),
            ]));
    return doc.save();
  }
}
