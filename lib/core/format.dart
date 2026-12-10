import 'package:intl/intl.dart';

final NumberFormat _usd = NumberFormat.currency(symbol: r'$', decimalDigits: 2);
final NumberFormat _usdCompact = NumberFormat.compactCurrency(
  symbol: r'$',
  decimalDigits: 1,
);
final DateFormat _time = DateFormat('HH:mm:ss.SSS');
final DateFormat _dateTime = DateFormat('MMM d, HH:mm:ss');

String formatUsd(double v) => _usd.format(v);

String formatUsdCompact(double v) =>
    v.abs() >= 100000 ? _usdCompact.format(v) : _usd.format(v);

/// Local execution time; adds the date when it is not today.
String formatFillTime(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  if (t.year == now.year && t.month == now.month && t.day == now.day) {
    return _time.format(t);
  }
  return _dateTime.format(t);
}

String formatRelative(int ms, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(
    DateTime.fromMillisecondsSinceEpoch(ms),
  );
  if (diff.inSeconds < 5) return 'just now';
  if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 48) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

/// Strips control/bidi characters from API-sourced strings before display.
String safeText(String s, {int maxLength = 32}) {
  final cleaned = s.replaceAll(
    RegExp(
      r'[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2066-\u2069]',
    ),
    '',
  );
  return cleaned.length > maxLength ? cleaned.substring(0, maxLength) : cleaned;
}
