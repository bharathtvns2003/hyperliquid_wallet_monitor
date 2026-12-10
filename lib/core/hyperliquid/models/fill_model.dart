import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';
import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';

abstract final class FillModel {
  static Fill? fromJson(Object? raw) {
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

// Spot is `@123` or `BASE/QUOTE`, HIP-3 is `dex:COIN`. Plain names are core perps.
bool isCorePerpCoin(String coin) => _corePerpCoin.hasMatch(coin);
