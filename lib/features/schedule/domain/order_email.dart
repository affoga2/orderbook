import '../../../core/database/database.dart';
import '../../../core/format.dart';
import 'order_details.dart';

/// A ready-written email telling the customer their order is ready or on its way.
/// The customer must have an email.
Uri orderEmail(OrderDetails d) {
  final news = d.order.fulfilment == Fulfilment.delivery
      ? 'Your order is out for delivery'
      : 'Your order is ready for pickup';
  final body = [
    'Hi ${d.customer.name},',
    '',
    '$news:',
    for (final i in d.items) '- ${formatQuantity(i.quantity)} ${i.unit} ${i.name}',
    '',
    if (d.outstanding > 0) ...['Balance to pay: ${peso(d.outstanding)}', ''],
    'Thank you!',
  ].join('\r\n');
  // Not queryParameters: it writes spaces as "+", which email apps show as is.
  return Uri(
    scheme: 'mailto',
    path: d.customer.email,
    query: 'subject=${Uri.encodeComponent(news)}&body=${Uri.encodeComponent(body)}',
  );
}
