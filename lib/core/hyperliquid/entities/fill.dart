import 'package:equatable/equatable.dart';

import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';

// Same key means the same trade, whichever source delivered it.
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
       symbol = coin.toUpperCase(),
       key = _keyFor(
         tid: tid,
         oid: oid,
         time: time,
         coin: coin,
         px: px,
         sz: sz,
       );

  final String coin;
  final String symbol; // upper-cased once, for filtering
  final String px; // kept as a string so we don't round
  final String sz;
  final FillSide side;

  final int time; // exchange ms
  final int tid;
  final int oid;
  final String hash;

  final String dir; // "Open Long", "Close Short", ...

  final double price;
  final double size;

  final double notional;

  // tid:oid, unless tid is 0 (some system fills), then the whole content.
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

  // Newest first. tid, then oid, breaks ties.
  @override
  int compareTo(Fill other) {
    final t = other.time.compareTo(time);
    if (t != 0) return t;
    final d = other.tid.compareTo(tid);
    if (d != 0) return d;
    return other.oid.compareTo(oid);
  }
}
