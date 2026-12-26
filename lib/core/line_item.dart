/// A name, quantity, unit and unit price (centavos), as typed by the user.
typedef LineInput = ({String name, double quantity, String unit, int unitPrice});

/// Line subtotal in centavos, rounded to the nearest centavo.
int lineTotal(double quantity, int unitPrice) => (quantity * unitPrice).round();
