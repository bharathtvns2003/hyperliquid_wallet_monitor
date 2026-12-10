import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_monitor/features/auth/data/models/auth_text_config.dart';

export 'package:wallet_monitor/features/auth/data/models/auth_text/auth_menu_text.dart';
export 'package:wallet_monitor/features/auth/data/models/auth_text/auth_sign_in_text.dart';
export 'package:wallet_monitor/features/auth/data/models/auth_text/auth_sign_out_reasons_text.dart';
export 'package:wallet_monitor/features/auth/data/models/auth_text_config.dart';

extension AuthTextContext on BuildContext {
  AuthTextConfig get authText => read<AuthTextConfig>();
}
