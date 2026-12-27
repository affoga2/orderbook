import 'dart:math';

import '../../../core/database/database.dart';
import '../../../core/line_item.dart';

enum PaymentStatus {
  paid('Paid'),
  downpayment('Downpayment'),
  unpaid('Unpaid');

  const PaymentStatus(this.label);
  final String label;
}

/// An order with everything that belongs to it, and the totals worked out.
class OrderDetails {
  const OrderDetails({
    required this.order,
    required this.customer,
    this.items = const [],
    this.payments = const [],
    this.reminders = const [],
  });

  final Order order;
  final Customer customer;
  final List<OrderItem> items;
  final List<Payment> payments;
  final List<Reminder> reminders;

  bool get isCancelled => order.status == OrderStatus.cancelled;

  /// Still needs work: neither done nor cancelled.
  bool get isOpen =>
      order.status == OrderStatus.pending || order.status == OrderStatus.confirmed;

  int get itemsTotal =>
      items.fold(0, (sum, i) => sum + lineTotal(i.quantity, i.unitPrice));
  int get total => itemsTotal + order.deliveryFee;
  int get paid => payments.fold(0, (sum, p) => sum + p.amount);
  int get downpayment => payments
      .where((p) => p.kind == PaymentKind.downpayment)
      .fold(0, (sum, p) => sum + p.amount);
  int get balance => max(0, total - paid);
  int get overpaid => max(0, paid - total);

  /// What the customer still owes; a cancelled order owes nothing.
  int get outstanding => isCancelled ? 0 : balance;

  PaymentStatus get paymentStatus => paid >= total
      ? PaymentStatus.paid
      : paid > 0
          ? PaymentStatus.downpayment
          : PaymentStatus.unpaid;

  String get itemsSummary => items.map((i) => i.name).join(', ');
}

/// The reminder choices offered on an order, in minutes before it is due.
const reminderChoices = {1440: '1 day before', 180: '3 hours before', 60: '1 hour before'};

typedef PlannedReminder =
    ({int id, int orderId, DateTime at, String title, String body, bool isDue});

/// Alerts that still have to fire: open orders only, soonest first. Every order
/// gets one at its due time, on top of the reminders chosen for it.
List<PlannedReminder> plannedReminders(
  List<OrderDetails> orders,
  DateTime now,
  String Function(DateTime) formatWhen,
) =>
    [
      for (final o in orders.where((o) => o.isOpen))
        for (final (id, minutes) in [
          // Negative, so it never clashes with a reminder's own id.
          (-o.order.id, 0),
          for (final r in o.reminders) (r.id, r.minutesBefore),
        ])
          (
            id: id,
            orderId: o.order.id,
            at: o.order.scheduledAt.subtract(Duration(minutes: minutes)),
            title: '${o.order.fulfilment == Fulfilment.delivery ? 'Delivery' : 'Pickup'}'
                '${minutes == 0 ? ' due now' : ''} for ${o.customer.name}',
            body: '${formatWhen(o.order.scheduledAt)} · ${o.itemsSummary}',
            isDue: minutes == 0,
          ),
    ].where((r) => r.at.isAfter(now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
