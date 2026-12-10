import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/app/config/models/app_text_config.dart';

export 'package:wallet_monitor/app/config/models/app_text/app_alert_banner_text.dart';
export 'package:wallet_monitor/app/config/models/app_text/app_errors_link_not_recognised_text.dart';
export 'package:wallet_monitor/app/config/models/app_text/app_errors_page_not_found_text.dart';
export 'package:wallet_monitor/app/config/models/app_text/app_errors_text.dart';
export 'package:wallet_monitor/app/config/models/app_text_config.dart';

extension AppTextContext on BuildContext {
  AppTextConfig get appText => read<AppTextConfig>();
}
