import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/trades/data/models/trades_text_config.dart';

export 'package:wallet_monitor/features/trades/data/models/trades_text/trades_filters_text.dart';
export 'package:wallet_monitor/features/trades/data/models/trades_text/trades_gaps_text.dart';
export 'package:wallet_monitor/features/trades/data/models/trades_text/trades_list_text.dart';
export 'package:wallet_monitor/features/trades/data/models/trades_text/trades_timings_text.dart';
export 'package:wallet_monitor/features/trades/data/models/trades_text/trades_wallet_text.dart';
export 'package:wallet_monitor/features/trades/data/models/trades_text_config.dart';

extension TradesTextContext on BuildContext {
  TradesTextConfig get tradesText => read<TradesTextConfig>();
}
