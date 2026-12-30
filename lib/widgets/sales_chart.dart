import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import 'common.dart';

class SalesChart extends StatelessWidget {
  const SalesChart({super.key, required this.daily});
  final Map<DateTime, double> daily;
  @override
  Widget build(BuildContext context) {
    final maximum = daily.values.fold<double>(0, (a, b) => a > b ? a : b);
    return AppCard(
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: daily.entries
                    .map((entry) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Tooltip(
                            message:
                                '${DateFormat('dd MMM').format(entry.key)}: ${money(entry.value)}',
                            child: Semantics(
                                label:
                                    '${DateFormat('dd MMM').format(entry.key)}: ${money(entry.value)}',
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      SizedBox(
                                          height: 120,
                                          width: 28,
                                          child: Align(
                                              alignment: Alignment.bottomCenter,
                                              child: Container(
                                                  height: maximum == 0 ||
                                                          entry.value == 0
                                                      ? 2
                                                      : 120 *
                                                          entry.value /
                                                          maximum,
                                                  decoration: BoxDecoration(
                                                      color: entry.value == 0
                                                          ? AppColors.border
                                                          : AppColors.primary,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6))))),
                                      const SizedBox(height: 8),
                                      Text(
                                          DateFormat('dd/MM').format(entry.key),
                                          style: const TextStyle(fontSize: 12)),
                                    ])))))
                    .toList())));
  }
}
