import 'package:equatable/equatable.dart';

enum FillSide { buy, sell }

/// A single executed trade from Hyperliquid's `userFills` /
/// `userFillsByTime` / WebSocket `userFills` payloads.
///
/// Two fills are equal when they are the same execution ([key]), regardless
/// of which source (history, snapshot, live) delivered them.
class Fill extends Equatable implements Comparable<Fill> {
  Fill({
    required this.coin,
    required this.px,
    required this.sz,
    required this.side,
    required this.time,
    required this.tid,
    required this.oid,
    required this.hash,
    required this.dir,
    required this.price,
    required this.size,
  }) : notional = price * size,
       key = _keyFor(
         tid: tid,
         oid: oid,
         time: time,
         coin: coin,
         px: px,
         sz: sz,
       );

  /// Raw decimal strings from the API, displayed verbatim to keep precision.
  final String coin;
  final String px;
  final String sz;
  final FillSide side;

  /// Execution time in ms since epoch (exchange clock).
  final int time;
  final int tid;
  final int oid;
  final String hash;

  /// e.g. "Open Long", "Close Short", "Short > Long". Shown as context only.
  final String dir;

  final double price;
  final double size;

  /// px * sz in USD (USDC) for the scoped USDC-quoted perps.
  final double notional;

  /// Stable dedupe key. `tid` identifies the trade; `oid` disambiguates the
  /// (rare) case where this wallet was on both sides of the same trade. Some
  /// system fills report tid 0, so those fall back to their full content.
  final String key;

  static String _keyFor({
    required int tid,
    required int oid,
    required int time,
    required String coin,
    required String px,
    required String sz,
  }) => tid != 0 ? '$tid:$oid' : '0:$oid:$time:$coin:$px:$sz';

  @override
  List<Object?> get props => [key];

  /// Newest first; ties broken by tid then oid so ordering is deterministic.
  @override
  int compareTo(Fill other) {
    final t = other.time.compareTo(time);
    if (t != 0) return t;
    final d = other.tid.compareTo(tid);
    if (d != 0) return d;
    return other.oid.compareTo(oid);
  }

  /// Parses one raw fill. Returns null for malformed entries instead of
  /// throwing, so a single bad record cannot break a whole response.
  static Fill? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final coin = raw['coin'];
    final px = raw['px'];
    final sz = raw['sz'];
    final side = raw['side'];
    final time = raw['time'];
    final tid = raw['tid'];
    final oid = raw['oid'];
    if (coin is! String || px is! String || sz is! String) return null;
    if (side != 'B' && side != 'A') return null;
    if (time is! int || time <= 0) return null;
    if (tid is! int || oid is! int) return null;
    final price = double.tryParse(px);
    final size = double.tryParse(sz);
    if (price == null || size == null) return null;
    if (!price.isFinite || !size.isFinite || price <= 0 || size <= 0) {
      return null;
    }
    if (coin.isEmpty || coin.length > 32) return null;
    final hash = raw['hash'];
    final dir = raw['dir'];
    return Fill(
      coin: coin,
      px: px,
      sz: sz,
      side: side == 'B' ? FillSide.buy : FillSide.sell,
      time: time,
      tid: tid,
      oid: oid,
      hash: hash is String && hash.length <= 80 ? hash : '',
      dir: dir is String && dir.length <= 40 ? dir : '',
      price: price,
      size: size,
    );
  }
}

final RegExp _corePerpCoin = RegExp(r'^[A-Za-z0-9]{1,20}$');

/// True for fills on Hyperliquid's original (core) perpetual venue, all of
/// which are USDC-quoted. Spot fills use `@index` or `BASE/QUOTE` names and
/// builder-deployed (HIP-3) perp venues use `dex:COIN`, so both are
/// excluded by requiring a plain alphanumeric coin name.
bool isCorePerpCoin(String coin) => _corePerpCoin.hasMatch(coin);

/// Result of parsing a list of raw fills.
class ParsedFills {
  ParsedFills({
    required this.inScope,
    required this.rawCount,
    required this.rawOldest,
    required this.rawNewest,
    required this.malformed,
  });

  /// Valid core-perp fills, unsorted.
  final List<Fill> inScope;

  /// Number of raw records (in or out of scope); used for pagination since
  /// API page limits count every fill.
  final int rawCount;

  /// Time bounds over all well-formed raw records, in or out of scope.
  final int? rawOldest;
  final int? rawNewest;
  final int malformed;

  static ParsedFills parse(Object? rawList) {
    if (rawList is! List) {
      throw const FormatException('Expected a list of fills');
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
      final fill = Fill.tryParse(raw);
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
