import 'package:intl/intl.dart';

final _peso = NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);

String peso(int centavos) => _peso.format(centavos / 100);

/// Centavos as an editable number, e.g. 12550 -> "125.50".
String pesoInput(int centavos) => centavos % 100 == 0
    ? '${centavos ~/ 100}'
    : (centavos / 100).toStringAsFixed(2);

/// Reads "1,250.50" as centavos; null when it isn't a valid amount.
int? parsePeso(String text) {
  final clean = text.replaceAll(RegExp(r'[₱,\s]'), '');
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(clean)) return null;
  return (double.parse(clean) * 100).round();
}

/// Reads a quantity above zero; null when invalid.
double? parseQuantity(String text) {
  final clean = text.trim();
  if (!RegExp(r'^(\d{1,6}(\.\d{1,3})?|\.\d{1,3})$').hasMatch(clean)) return null;
  final value = double.parse(clean);
  return value > 0 ? value : null;
}

String formatQuantity(double q) =>
    q == q.roundToDouble() ? '${q.toInt()}' : '$q';

String formatDay(DateTime d) => DateFormat('EEE, MMM d, y').format(d);
String formatTime(DateTime d) => DateFormat('h:mm a').format(d);
String formatDayTime(DateTime d) => DateFormat('EEE, MMM d · h:mm a').format(d);

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

String? emptyToNull(String text) => text.trim().isEmpty ? null : text.trim();
