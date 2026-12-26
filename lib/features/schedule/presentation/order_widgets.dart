import 'package:flutter/material.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/widgets/common.dart';
import '../domain/order_details.dart';
import 'order_detail_page.dart';

const statusLabels = {
  OrderStatus.pending: 'Pending',
  OrderStatus.confirmed: 'Confirmed',
  OrderStatus.done: 'Done',
  OrderStatus.cancelled: 'Cancelled',
};

class PaymentBadge extends StatelessWidget {
  const PaymentBadge(this.status, {super.key});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      // The color scheme has no green, and paid should read as good news.
      PaymentStatus.paid => c.brightness == Brightness.dark
          ? (const Color(0xFF12402B), const Color(0xFFA6EBC6))
          : (const Color(0xFFD3F3E1), const Color(0xFF0B5533)),
      PaymentStatus.downpayment => (c.tertiaryContainer, c.onTertiaryContainer),
      PaymentStatus.unpaid => (c.errorContainer, c.onErrorContainer),
    };
    return StatusBadge(status.label, color: bg, onColor: fg);
  }
}

class OrderRow extends StatelessWidget {
  const OrderRow(this.details, {super.key, this.inHistory = false});

  final OrderDetails details;

  /// In a customer's history: lead with the date and list the money.
  final bool inHistory;

  @override
  Widget build(BuildContext context) {
    final d = details;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final status = statusLabels[d.order.status]!;
    final time = formatTime(d.order.scheduledAt);
    return InkWell(
      onTap: () => openPage(context, OrderDetailPage(orderId: d.order.id)),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.outlineVariant))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Line(
            Text(inHistory ? formatDayTime(d.order.scheduledAt) : d.customer.name,
                style: text.titleMedium),
            inHistory ? null : Text(peso(d.total), style: text.titleMedium),
          ),
          const SizedBox(height: 2),
          _Line(
            Text(inHistory ? status : '$time · $status', style: muted),
            d.isCancelled
                ? null
                : Text(
                    d.paymentStatus.label,
                    style: muted?.copyWith(
                      color: switch (d.paymentStatus) {
                        PaymentStatus.paid => null,
                        PaymentStatus.downpayment => colors.tertiary,
                        PaymentStatus.unpaid => colors.error,
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            d.items
                .map((i) => '${formatQuantity(i.quantity)} ${i.unit} ${i.name}')
                .join(', '),
            style: muted,
            maxLines: inHistory ? null : 2,
            overflow: inHistory ? null : TextOverflow.ellipsis,
          ),
          if (inHistory) ...[
            const SizedBox(height: 8),
            AmountRow('Total', peso(d.total)),
            AmountRow('Downpayment', peso(d.downpayment)),
            AmountRow('Balance', peso(d.outstanding)),
          ],
        ]),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.left, this.right);

  final Widget left;
  final Widget? right;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [Expanded(child: left), ?right],
      );
}
