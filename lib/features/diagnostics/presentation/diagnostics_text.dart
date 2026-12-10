import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text_config.dart';

export 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_api_log_text.dart';
export 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_performance_text.dart';
export 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_timings_text.dart';
export 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text_config.dart';

extension DiagnosticsTextContext on BuildContext {
  DiagnosticsTextConfig get diagnosticsText => read<DiagnosticsTextConfig>();
}
