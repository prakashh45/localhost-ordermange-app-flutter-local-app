import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/token_service.dart';
import '../services/report_service.dart';
import '../widgets/sales_chart.dart';
import '../theme/app_colors.dart';
import '../widgets/business_title.dart';
import '../widgets/common.dart';
import 'tokens_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: switch (_index) {
          0 => const _Dashboard(),
          1 => const TokensScreen(),
          2 => const ReportsScreen(),
          _ => const SettingsScreen()
        },
        bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (index) => setState(() => _index = index),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'Tokens'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Reports'),
              NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view),
                  label: 'More'),
            ]),
      );
}

class _Dashboard extends StatefulWidget {
  const _Dashboard();
  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  Map<String, dynamic>? _summary;
  List<TokenRecord> _tokens = [];
  SalesReport? _trend;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final summary = await DatabaseService.instance.todaySummary();
      final tokens = await TokenService.instance.list(day: DateTime.now());
      final today = DateUtils.dateOnly(DateTime.now());
      final trend = await ReportService.instance
          .load(today.subtract(const Duration(days: 6)), today);
      if (mounted) {
        setState(() {
          _summary = summary;
          _tokens = tokens;
          _trend = trend;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const BusinessTitle()),
        body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                          color: AppColors.dark,
                          borderRadius: BorderRadius.circular(24)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                DateFormat('EEEE, dd MMM')
                                    .format(DateTime.now()),
                                style: const TextStyle(
                                    color: AppColors.textOnDark)),
                            const SizedBox(height: 12),
                            const Text("Today's sales",
                                style: TextStyle(
                                    color: AppColors.textOnDark, fontSize: 16)),
                            const SizedBox(height: 8),
                            FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(money(_summary?['sales'] ?? 0),
                                    style: const TextStyle(
                                        color: AppColors.textOnDark,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800))),
                            const SizedBox(height: 12),
                            const Text('From saved bills and tokens',
                                style: TextStyle(
                                    color: AppColors.textOnDark, fontSize: 12)),
                            const SizedBox(height: 8),
                            Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                    height: 5,
                                    width: 96,
                                    decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius:
                                            BorderRadius.circular(8)))),
                          ])),
                  const SizedBox(height: 16),
                  LayoutBuilder(builder: (context, constraints) {
                    final columns =
                        MediaQuery.textScalerOf(context).scale(14) > 20 ? 2 : 3;
                    final width =
                        (constraints.maxWidth - 12 * (columns - 1)) / columns;
                    return Wrap(spacing: 12, runSpacing: 12, children: [
                      _metric(
                          'Tokens today',
                          '${_tokens.where((t) => !t.cancelled).length}',
                          Icons.receipt_long_outlined,
                          width),
                      _metric('Draft orders', '${_summary?['draft'] ?? 0}',
                          Icons.edit_note, width),
                      _metric('Low stock', '${_summary?['low'] ?? 0}',
                          Icons.inventory_2_outlined, width),
                    ]);
                  }),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const TokensScreen(startNew: true)));
                        if (mounted) await _load();
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('New token')),
                  const SizedBox(height: 24),
                  if (_trend != null) ...[
                    const SectionTitle(
                        title: 'Sales trend', subtitle: 'Last seven days'),
                    const SizedBox(height: 12),
                    SalesChart(daily: _trend!.daily),
                    const SizedBox(height: 24),
                  ],
                  const SectionTitle(
                      title: 'Recent tokens',
                      subtitle: 'Your latest drafts and saved tokens'),
                  const SizedBox(height: 12),
                  if (_failed)
                    OutlinedButton(
                        onPressed: _load,
                        child: const Text('Retry loading dashboard')),
                  if (_tokens.isEmpty && !_failed)
                    const AppCard(
                        child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Ready for your first token today.'))),
                  ..._tokens.take(5).map((token) => Card(
                      child: ListTile(
                          leading: const Icon(Icons.receipt_long_outlined),
                          title: Text(token.label),
                          subtitle: Text(token.cancelled
                              ? 'Cancelled'
                              : token.closed
                                  ? 'Saved • ${token.mode}'
                                  : 'Draft'),
                          trailing: Text(money(token.total)),
                          onTap: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const TokensScreen()));
                            if (mounted) await _load();
                          }))),
                  const SizedBox(height: 24),
                  const AppCard(
                      child: Row(children: [
                    Icon(Icons.offline_bolt_outlined, color: AppColors.success),
                    SizedBox(width: 12),
                    Expanded(
                        child: Text(
                            'Works offline\nYour restaurant data stays on this device.'))
                  ])),
                  const SizedBox(height: 24),
                  const Text('Built by Prakash Patil',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ])),
      );
  Widget _metric(String title, String value, IconData icon, double width) =>
      SizedBox(
          width: width,
          child: AppCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Icon(icon, color: AppColors.dark),
                const SizedBox(height: 8),
                Text(value,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800)),
                Text(title,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ])));
}
