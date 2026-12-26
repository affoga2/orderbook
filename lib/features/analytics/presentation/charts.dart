import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/format.dart';
import '../domain/sales_summary.dart';

/// Sales per day or month; touch a bar for its exact amount.
class SalesChart extends StatelessWidget {
  const SalesChart(this.summary, {super.key});

  final SalesSummary summary;

  /// A round step that gives about four grid lines.
  static double _step(double max) {
    final raw = max / 4;
    final magnitude = pow(10, (log(raw) / ln10).floor()).toDouble();
    for (final m in [1, 2, 5]) {
      if (raw <= m * magnitude) return m * magnitude;
    }
    return 10 * magnitude;
  }

  @override
  Widget build(BuildContext context) {
    final points = summary.points;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final best = points.reduce((a, b) => b.amount > a.amount ? b : a);
    final step = _step(best.amount / 100);
    final top = (best.amount / 100 / step).ceil() * step;
    final labelStyle = theme.textTheme.labelSmall;
    final compact = NumberFormat.compact(locale: 'en_PH');
    final short = DateFormat(summary.byMonth ? 'MMM' : 'd');
    final long = DateFormat(summary.byMonth ? 'MMMM y' : 'EEE, MMM d');
    final every = max(1, (points.length / 7).ceil());

    return Semantics(
      label: 'Sales chart. Best: ${long.format(best.start)}, ${peso(best.amount)}.',
      child: LayoutBuilder(builder: (context, box) {
        final width = ((box.maxWidth - 44) / points.length - 2).clamp(2.0, 24.0);
        return SizedBox(
          height: 220,
          child: BarChart(BarChartData(
            maxY: top,
            barGroups: [
              for (final (i, p) in points.indexed)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: p.amount / 100,
                    width: width,
                    color: colors.primary,
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(min(4, width / 2))),
                  ),
                ]),
            ],
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: step,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: colors.outlineVariant, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  interval: step,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text('₱${compact.format(value)}', style: labelStyle),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) => value.toInt() % every != 0
                      ? const SizedBox()
                      : SideTitleWidget(
                          meta: meta,
                          child: Text(short.format(points[value.toInt()].start),
                              style: labelStyle),
                        ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchExtraThreshold: const EdgeInsets.symmetric(horizontal: 4, vertical: 200),
              touchTooltipData: BarTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => colors.inverseSurface,
                getTooltipItem: (_, i, _, _) => BarTooltipItem(
                  '${long.format(points[i].start)}\n${peso(points[i].amount)}',
                  TextStyle(color: colors.onInverseSurface),
                ),
              ),
            ),
          )),
        );
      }),
    );
  }
}

/// Ranked bars, each labelled with its name and amount.
class TopProductsChart extends StatelessWidget {
  const TopProductsChart(this.products, {super.key});

  final List<ProductSales> products;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final most = max(1, products.first.amount);
    return Column(children: [
      for (final p in products)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('${p.name} (${formatQuantity(p.quantity)})')),
              const SizedBox(width: 12),
              Text(peso(p.amount)),
            ]),
            const SizedBox(height: 4),
            FractionallySizedBox(
              widthFactor: max(0.01, p.amount / most),
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                ),
              ),
            ),
          ]),
        ),
    ]);
  }
}

/// One bar split between new and regular customers, with counts beside it.
class CustomerSplitChart extends StatelessWidget {
  const CustomerSplitChart({
    super.key,
    required this.newCustomers,
    required this.regularCustomers,
  });

  final int newCustomers;
  final int regularCustomers;

  @override
  Widget build(BuildContext context) {
    // Blue and gold stay distinct for color-blind readers.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final parts = [
      ('Regular', regularCustomers, Color(dark ? 0xFF8C9DFF : 0xFF2340E0)),
      ('New', newCustomers, Color(dark ? 0xFFFFD84D : 0xFFB87A00)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Row(spacing: 2, children: [
          for (final (_, count, color) in parts)
            if (count > 0)
              Expanded(flex: count, child: Container(height: 20, color: color)),
        ]),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 24, runSpacing: 4, children: [
        for (final (label, count, color) in parts)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, color: color),
            const SizedBox(width: 8),
            Text('$label: $count'),
          ]),
      ]),
    ]);
  }
}
