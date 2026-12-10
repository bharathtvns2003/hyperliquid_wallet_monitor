import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/features/trades/data/models/page_result.dart';
import 'package:wallet_monitor/features/trades/data/sources/fills_remote.dart';

// Walks userFillsByTime forward from a start time. The API returns the
// *oldest* 2000 fills in [start, end], so each page starts where the last
// one ended.
class FillsPager {
  FillsPager(this._remote, this._address);

  final FillsRemote _remote;
  final String _address;

  // Null if `stale` turns true while a request is in flight.
  Future<PageResult?> forward(
    int start,
    int end, {
    required int maxPages,
    required bool Function() stale,
  }) async {
    final fills = <Fill>[];
    int? oldest;
    int? reached;
    var malformed = 0;
    var cursor = start;
    for (var page = 0; page < maxPages; page++) {
      final r = await _remote.userFillsByTime(
        _address,
        startTime: cursor,
        endTime: end,
      );
      if (stale()) return null;
      final p = r.fills;
      malformed += p.malformed;
      fills.addAll(p.inScope);
      if (p.rawOldest != null && (oldest == null || p.rawOldest! < oldest)) {
        oldest = p.rawOldest;
      }
      if (p.rawNewest != null) reached = p.rawNewest;
      if (p.rawCount < kFillsPageLimit) {
        return PageResult(
          fills,
          oldest,
          reached,
          complete: true,
          malformed: malformed,
        );
      }
      // A full page whose newest fill equals the cursor cannot advance.
      if (p.rawNewest == null || p.rawNewest! <= cursor) break;
      cursor = p.rawNewest!;
    }
    return PageResult(
      fills,
      oldest,
      reached,
      complete: false,
      malformed: malformed,
    );
  }
}
