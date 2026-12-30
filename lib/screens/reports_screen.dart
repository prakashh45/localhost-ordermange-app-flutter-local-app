import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/report_service.dart';
import '../services/records_service.dart';
import '../services/token_service.dart';
import '../services/token_pdf_service.dart';
import '../services/document_save_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'pdf_preview_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _start = DateUtils.dateOnly(DateTime.now());
  DateTime _end = DateUtils.dateOnly(DateTime.now());
  SalesReport? _report;
  Map<String, double> _extra = {};
  String _range = 'Today';
  bool _failed = false;
  bool _loading = true;
  bool _saving = false;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final report = await ReportService.instance.load(_start, _end);
      final extra = await RecordsService.instance
          .summary(_start, DateTime(_end.year, _end.month, _end.day + 1));
      if (mounted && request == _request) {
        setState(() {
          _report = report;
          _extra = extra;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  void _quick(String range) {
    final now = DateUtils.dateOnly(DateTime.now());
    setState(() {
      _range = range;
      _end = now;
      _start = range == 'This week'
          ? now.subtract(Duration(days: now.weekday - 1))
          : range == 'This month'
              ? DateTime(now.year, now.month)
              : now;
    });
    _load();
  }

  Future<void> _dates() async {
    final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        initialDateRange: DateTimeRange(start: _start, end: _end));
    if (range == null || !mounted) return;
    setState(() {
      _start = range.start;
      _end = range.end;
      _range = 'Custom';
    });
    await _load();
  }

  Future<void> _save() async {
    if (_report == null || _saving || _loading) return;
    setState(() => _saving = true);
    final report = _report!;
    try {
      final bytes =
          await TokenPdfService.review(report.start, report.end, report.tokens);
      final path = await DocumentSaveService.savePdf(
          title: 'Save review PDF',
          filename:
              'Review-${DateFormat('yyyyMMdd').format(report.start)}-${DateFormat('yyyyMMdd').format(report.end)}.pdf',
          bytes: bytes);
      if (mounted && path != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Review PDF saved.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to save review PDF.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Reports'), actions: [
        IconButton(
            tooltip: 'Choose date range',
            onPressed: _dates,
            icon: const Icon(Icons.date_range_outlined))
      ]),
      body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Today', 'This week', 'This month']
                        .map((range) => ChoiceChip(
                            label: Text(range),
                            selected: _range == range,
                            onSelected: (_) => _quick(range)))
                        .toList()),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                    onPressed: _dates,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                        '${DateFormat('dd MMM yyyy').format(_start)} – ${DateFormat('dd MMM yyyy').format(_end)}')),
                if (_range == 'This week')
                  const Text('Week starts on Monday.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 16),
                if (_loading) const LinearProgressIndicator(),
                if (_failed)
                  FilledButton(
                      onPressed: _load,
                      child: const Text('Retry loading report')),
                if (report != null && !_loading && !_failed) ...[
                  AppCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('Total sales'),
                        const SizedBox(height: 8),
                        FittedBox(
                            child: Text(money(report.total),
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800))),
                        const SizedBox(height: 8),
                        Text('${report.tokens.length} saved tokens and bills')
                      ])),
                  const SizedBox(height: 16),
                  ...paymentModes.map((mode) => Card(
                      child: ListTile(
                          title: Text(mode),
                          trailing: Text(money(report.forMode(mode)),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700))))),
                  const SizedBox(height: 16),
                  const SectionTitle(title: 'By order type'),
                  for (final type in OrderType.values)
                    _row(type.label, money(report.forType(type))),
                  const SizedBox(height: 16),
                  const SectionTitle(
                      title: 'Money and stock',
                      subtitle:
                          'Profit counts items with a purchase price, before discounts'),
                  _row('Estimated gross profit', money(_extra['profit'] ?? 0)),
                  _row('Customers owe you', money(_extra['customerDue'] ?? 0)),
                  _row('You owe suppliers', money(_extra['supplierDue'] ?? 0)),
                  _row('Stock value', money(_extra['stockValue'] ?? 0)),
                  _row('Low stock items',
                      '${(_extra['lowStock'] ?? 0).toInt()}'),
                  const SizedBox(height: 24),
                  const SectionTitle(
                      title: 'Sales by day',
                      subtitle: 'Saved totals, including later edits'),
                  const SizedBox(height: 16),
                  _chart(report),
                  const SizedBox(height: 24),
                  const SectionTitle(
                      title: 'Top items', subtitle: 'Ranked by sales amount'),
                  if (report.topItems.isEmpty)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No item sales for this period.')),
                  ...report.topItems.map((item) => Card(
                      child: ListTile(
                          leading: const Icon(Icons.restaurant_outlined),
                          title: Text('${item['name']} (${item['unit']})'),
                          subtitle: Text('${item['qty']} sold'),
                          trailing: Text(money(item['sales'] as num))))),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.save_alt),
                      label: Text(_saving ? 'Saving…' : 'Export PDF')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PdfPreviewScreen(
                                  billNo: 'Sales review',
                                  generatePdf: () => TokenPdfService.review(
                                      report.start,
                                      report.end,
                                      report.tokens)))),
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Preview, print or share')),
                  const SizedBox(height: 24),
                  const Text('Built by Prakash Patil',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ],
              ])),
    );
  }

  Widget _row(String label, String value) => Card(
      child: ListTile(
          title: Text(label),
          trailing: Text(value,
              style: const TextStyle(fontWeight: FontWeight.w700))));

  Widget _chart(SalesReport report) {
    final values = report.daily;
    final maximum = values.values.fold<double>(0, (a, b) => a > b ? a : b);
    return AppCard(
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: values.entries
                    .map((entry) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Tooltip(
                            message:
                                '${DateFormat('dd MMM').format(entry.key)}: ${money(entry.value)}',
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  SizedBox(
                                      height: 140,
                                      width: 32,
                                      child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: Container(
                                              height: maximum == 0 ||
                                                      entry.value == 0
                                                  ? 2
                                                  : 140 * entry.value / maximum,
                                              decoration: BoxDecoration(
                                                  color: entry.value == 0
                                                      ? AppColors.border
                                                      : AppColors.primary,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          6))))),
                                  const SizedBox(height: 8),
                                  Text(DateFormat('dd/MM').format(entry.key),
                                      style: const TextStyle(fontSize: 12)),
                                ]))))
                    .toList())));
  }
}
