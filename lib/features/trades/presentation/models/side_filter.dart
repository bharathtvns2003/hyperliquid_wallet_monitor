import 'package:wallet_monitor/core/hyperliquid/entities/fill_side.dart';

// The side segments on the wallet screen. `all` means no side filter.
enum SideFilter {
  all,
  buy,
  sell;

  static SideFilter of(FillSide? side) => switch (side) {
    null => all,
    FillSide.buy => buy,
    FillSide.sell => sell,
  };

  FillSide? get side => switch (this) {
    all => null,
    buy => FillSide.buy,
    sell => FillSide.sell,
  };
}
