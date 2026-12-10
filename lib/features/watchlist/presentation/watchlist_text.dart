import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/watchlist/data/models/watchlist_text_config.dart';

export 'package:wallet_monitor/features/watchlist/data/models/watchlist_text/watchlist_tile_text.dart';
export 'package:wallet_monitor/features/watchlist/data/models/watchlist_text_config.dart';

extension WatchlistTextContext on BuildContext {
  WatchlistTextConfig get watchlistText => read<WatchlistTextConfig>();
}
