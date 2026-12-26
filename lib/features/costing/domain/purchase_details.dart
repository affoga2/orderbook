import '../../../core/database/database.dart';
import '../../../core/line_item.dart';

extension PurchaseItemCost on PurchaseItem {
  int get estimated => lineTotal(quantity, unitPrice);

  /// Zero until bought, then the amount entered or else the estimate.
  int get actual => bought ? actualPaid ?? estimated : 0;
}

class PurchaseDetails {
  const PurchaseDetails(this.list, this.items);

  final PurchaseList list;
  final List<PurchaseItem> items;

  int get estimatedTotal => items.fold(0, (sum, i) => sum + i.estimated);
  int get actualTotal => items.fold(0, (sum, i) => sum + i.actual);
  int get boughtCount => items.where((i) => i.bought).length;

  /// Above zero when the items bought so far cost more than estimated.
  int get overBudget =>
      items.where((i) => i.bought).fold(0, (sum, i) => sum + i.actual - i.estimated);
}
