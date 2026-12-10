import 'package:wallet_monitor/features/alerts/domain/entities/threshold_error.dart';

// JSON doubles get weird past this.
const double kMaxThreshold = 1e12;

ThresholdError? validateThreshold(double? value) {
  if (value == null) return ThresholdError.notANumber;
  if (!value.isFinite) return ThresholdError.notFinite;
  if (value <= 0) return ThresholdError.notPositive;
  if (value > kMaxThreshold) return ThresholdError.tooLarge;
  return null;
}

// px * sz >= threshold, exactly. Doubles get the boundary wrong:
// 1000.02 * 7 == 7000.139999999999 < 7000.14. The API sends px and sz as
// decimal strings, and a threshold's shortest toString() is the number the
// user typed, so all three compare as scaled integers.
bool meetsThreshold({
  required String px,
  required String sz,
  required double threshold,
}) {
  final p = _Decimal.tryParse(px);
  final s = _Decimal.tryParse(sz);
  final t = _Decimal.tryParse(threshold.toString());
  if (p == null || s == null || t == null) {
    return double.parse(px) * double.parse(sz) >= threshold;
  }
  final product = _Decimal(p.units * s.units, p.scale + s.scale);
  return product.compareTo(t) >= 0;
}

// units / 10^scale
class _Decimal {
  _Decimal(this.units, this.scale);

  final BigInt units;
  final int scale;

  static final _pattern = RegExp(r'^(-?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$');

  static _Decimal? tryParse(String raw) {
    final m = _pattern.firstMatch(raw.trim());
    if (m == null) return null;
    final whole = m.group(2) ?? '';
    final frac = m.group(3) ?? '';
    if (whole.isEmpty && frac.isEmpty) return null;
    var units = BigInt.parse('$whole$frac'.isEmpty ? '0' : '$whole$frac');
    if (m.group(1) == '-') units = -units;
    var scale = frac.length - int.parse(m.group(4) ?? '0');
    if (scale < 0) {
      units *= BigInt.from(10).pow(-scale);
      scale = 0;
    }
    return _Decimal(units, scale);
  }

  int compareTo(_Decimal other) {
    final common = scale > other.scale ? scale : other.scale;
    return _at(common).compareTo(other._at(common));
  }

  BigInt _at(int target) => units * BigInt.from(10).pow(target - scale);
}

// "10000", "10,000", "$10,000.50". Rejects 1e5.
// Commas must group thousands: "10,5" is rejected, not read as 105.
double? parseThresholdInput(String input) {
  final match = _thresholdInput.firstMatch(input.trim());
  if (match == null) return null;
  return double.tryParse(match.group(1)!.replaceAll(',', ''));
}

final _thresholdInput = RegExp(r'^\$?((?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?)$');
