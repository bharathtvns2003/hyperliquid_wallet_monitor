import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/connection/data/models/connection_text_config.dart';

export 'package:wallet_monitor/features/connection/data/models/connection_text/connection_badge_text.dart';
export 'package:wallet_monitor/features/connection/data/models/connection_text/connection_banner_text.dart';
export 'package:wallet_monitor/features/connection/data/models/connection_text_config.dart';

extension ConnectionTextContext on BuildContext {
  ConnectionTextConfig get connectionText => read<ConnectionTextConfig>();
}
