import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/models/fill_model.dart';

class ParsedFills {
  ParsedFills({
    required this.inScope,
    required this.rawCount,
    required this.rawOldest,
    required this.rawNewest,
    required this.malformed,
  });

  final List<Fill> inScope;

  // Page limits count every fill, including ones we throw out.
  final int rawCount;

  // Across all well-formed fills, not just the ones we keep.
  final int? rawOldest;
  final int? rawNewest;
  final int malformed;

  static ParsedFills parse(Object? rawList) {
    if (rawList is! List) {
      throw const FormatException();
    }
    final inScope = <Fill>[];
    int? oldest;
    int? newest;
    var malformed = 0;
    for (final raw in rawList) {
      final t = raw is Map ? raw['time'] : null;
      if (t is int && t > 0) {
        if (oldest == null || t < oldest) oldest = t;
        if (newest == null || t > newest) newest = t;
      }
      final fill = FillModel.fromJson(raw);
      if (fill == null) {
        malformed++;
        continue;
      }
      if (isCorePerpCoin(fill.coin)) inScope.add(fill);
    }
    return ParsedFills(
      inScope: inScope,
      rawCount: rawList.length,
      rawOldest: oldest,
      rawNewest: newest,
      malformed: malformed,
    );
  }
}
