import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/core/config/models/core_text_config.dart';

export 'package:wallet_monitor/core/config/models/core_text/core_api_text.dart';
export 'package:wallet_monitor/core/config/models/core_text/core_common_text.dart';
export 'package:wallet_monitor/core/config/models/core_text/core_relative_time_text.dart';
export 'package:wallet_monitor/core/config/models/core_text/core_side_text.dart';
export 'package:wallet_monitor/core/config/models/core_text/core_socket_text.dart';
export 'package:wallet_monitor/core/config/models/core_text/core_wallet_config_text.dart';
export 'package:wallet_monitor/core/config/models/core_text_config.dart';

extension CoreTextContext on BuildContext {
  CoreTextConfig get coreText => read<CoreTextConfig>();
}
