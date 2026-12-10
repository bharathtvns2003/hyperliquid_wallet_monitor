import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/alerts/data/models/alerts_text_config.dart';

export 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_details_text.dart';
export 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_inbox_text.dart';
export 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_settings_text.dart';
export 'package:wallet_monitor/features/alerts/data/models/alerts_text/alerts_validation_text.dart';
export 'package:wallet_monitor/features/alerts/data/models/alerts_text_config.dart';

extension AlertsTextContext on BuildContext {
  AlertsTextConfig get alertsText => read<AlertsTextConfig>();
}
