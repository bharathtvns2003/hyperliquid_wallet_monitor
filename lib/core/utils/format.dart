import 'package:intl/intl.dart';

final NumberFormat _usd = NumberFormat.currency(symbol: r'$', decimalDigits: 2);
final NumberFormat _usdCompact = NumberFormat.compactCurrency(
  symbol: r'$',
  decimalDigits: 1,
);
final DateFormat _dateTime = DateFormat('MMM d, yyyy  HH:mm:ss');

String formatUsd(double v) => _usd.format(v);

String formatUsdCompact(double v) =>
    v.abs() >= 100000 ? _usdCompact.format(v) : _usd.format(v);

String formatFillTime(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  return _dateTime.format(t);
}

String safeText(String s, {int maxLength = 32}) {
  final cleaned = s.replaceAll(
    RegExp(
      r'[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2066-\u2069]',
    ),
    '',
  );
  return cleaned.length > maxLength ? cleaned.substring(0, maxLength) : cleaned;
}

// Null when the scrubbed text is empty, so callers can fall back to their
// own sentence.
String? visibleText(String? raw, {int maxLength = 200}) {
  if (raw == null) return null;
  final cleaned = safeText(raw, maxLength: maxLength);
  return cleaned.isEmpty ? null : cleaned;
}
