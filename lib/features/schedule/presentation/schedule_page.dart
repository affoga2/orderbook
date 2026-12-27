import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../settings/presentation/settings_page.dart';
import '../domain/order_details.dart';
import 'order_form.dart';
import 'order_widgets.dart';

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  DateTime _day = dayOf(DateTime.now());
  late DateTime _month = _day;
  CalendarFormat _format = CalendarFormat.week;

  void _select(DateTime day) => setState(() => _month = _day = dayOf(day));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Schedule'), actions: const [SettingsButton()]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New order'),
          onPressed: () => openPage(context, OrderForm(day: _day)),
        ),
        body: AsyncBody(value: ref.watch(ordersProvider), builder: _content),
      );

  Widget _content(List<OrderDetails> orders) {
    final now = DateTime.now();
    final today = dayOf(now);
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final byDay = <DateTime, List<OrderDetails>>{};
    for (final o in orders) {
      (byDay[dayOf(o.order.scheduledAt)] ??= []).add(o);
    }
    final openToday = (byDay[today] ?? []).where((o) => o.isOpen).toList();
    final upcoming = orders
        .where((o) => o.isOpen && !o.order.scheduledAt.isBefore(tomorrow))
        .toList();
    final next = openToday.where((o) => o.order.scheduledAt.isAfter(now)).firstOrNull;
    final onDay = byDay[_day] ?? [];
    final colors = Theme.of(context).colorScheme;

    return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
      _SummaryLine(
        '${_count(openToday.length)} today',
        next != null
            ? 'next at ${formatTime(next.order.scheduledAt)}'
            : openToday.isEmpty
                ? null
                : 'past their time',
        onTap: () => _select(today),
      ),
      if (upcoming.isNotEmpty)
        _SummaryLine(
          '${upcoming.length} upcoming',
          'next ${formatDayTime(upcoming.first.order.scheduledAt)}',
          onTap: () => _select(upcoming.first.order.scheduledAt),
        ),
      TableCalendar<OrderDetails>(
        firstDay: DateTime.utc(2020),
        lastDay: DateTime.utc(now.year + 5, 12, 31),
        focusedDay: _month,
        startingDayOfWeek: StartingDayOfWeek.monday,
        availableGestures: AvailableGestures.horizontalSwipe,
        calendarFormat: _format,
        availableCalendarFormats: const {
          CalendarFormat.month: 'Month',
          CalendarFormat.week: 'Week',
        },
        onFormatChanged: (format) => setState(() => _format = format),
        headerStyle: HeaderStyle(
          titleTextStyle: Theme.of(context).textTheme.titleMedium!,
          formatButtonDecoration: const BoxDecoration(),
          formatButtonPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          formatButtonTextStyle: TextStyle(color: colors.primary),
        ),
        rowHeight: 48,
        daysOfWeekHeight: 24,
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: colors.onSurfaceVariant),
          weekendStyle: TextStyle(color: colors.onSurfaceVariant),
        ),
        selectedDayPredicate: (d) => isSameDay(d, _day),
        eventLoader: (d) =>
            (byDay[dayOf(d)] ?? []).where((o) => !o.isCancelled).toList(),
        onDaySelected: (day, _) => _select(day),
        onPageChanged: (month) => _month = month,
        calendarBuilders: CalendarBuilders(
          markerBuilder: (_, _, orders) => orders.isEmpty
              ? null
              : PositionedDirectional(
                  top: 0,
                  end: 2,
                  child: Semantics(
                    label: _count(orders.length),
                    excludeSemantics: true,
                    child: Container(
                      // The edge keeps it readable against the selected day.
                      padding: const EdgeInsets.all(2),
                      decoration:
                          ShapeDecoration(color: colors.surface, shape: const StadiumBorder()),
                      child: Badge.count(
                        count: orders.length,
                        backgroundColor: colors.primary,
                        textColor: colors.onPrimary,
                      ),
                    ),
                  ),
                ),
        ),
        calendarStyle: CalendarStyle(
          selectedDecoration:
              BoxDecoration(color: colors.primary, shape: BoxShape.circle),
          selectedTextStyle: TextStyle(color: colors.onPrimary),
          todayDecoration:
              BoxDecoration(color: colors.surfaceContainerHighest, shape: BoxShape.circle),
          todayTextStyle: TextStyle(color: colors.onSurface),
          weekendTextStyle: TextStyle(color: colors.onSurface),
          outsideTextStyle: TextStyle(color: colors.outline),
        ),
      ),
      SectionTitle(_day == today ? 'Today' : formatDay(_day)),
      if (onDay.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(orders.isEmpty
              ? 'No orders yet. Tap "New order" to add your first booking.'
              : 'No orders on this day. Tap "New order" to book one.'),
        )
      else
        for (final o in onDay) OrderRow(o),
    ]);
  }
}

String _count(int orders) => orders == 1 ? '1 order' : '$orders orders';

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.count, this.detail, {required this.onTap});

  final String count;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Text.rich(TextSpan(
          text: count,
          style: theme.textTheme.titleMedium,
          children: [
            if (detail != null)
              TextSpan(
                text: ' · $detail',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
          ],
        )),
      ),
    );
  }
}
