import '../../../core/database/database.dart';
import '../../schedule/domain/order_details.dart';

/// A customer with their orders, newest first.
class CustomerSummary {
  CustomerSummary(this.customer, Iterable<OrderDetails> allOrders)
      : orders = allOrders
            .where((o) => o.customer.id == customer.id)
            .toList()
            .reversed
            .toList();

  final Customer customer;
  final List<OrderDetails> orders;

  Iterable<OrderDetails> get _active => orders.where((o) => !o.isCancelled);

  int get orderCount => _active.length;

  /// Money received so far; cancelled orders are left out.
  int get totalSpent => _active.fold(0, (sum, o) => sum + o.paid - o.overpaid);
  int get outstanding => _active.fold(0, (sum, o) => sum + o.outstanding);

  bool suggestRegular(int afterOrders) =>
      customer.tag == CustomerTag.newCustomer && orderCount >= afterOrders;
}
