import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/auth/data/models/auth_text/auth_menu_text.dart';
import 'package:wallet_monitor/features/auth/data/models/auth_text/auth_sign_in_text.dart';
import 'package:wallet_monitor/features/auth/data/models/auth_text/auth_sign_out_reasons_text.dart';

// Parsed from auth_text.json. Keys must match the JSON.
class AuthTextConfig {
  AuthTextConfig.fromJson(Json json)
    : signIn = AuthSignInText.fromJson(json.section('signIn')),
      menu = AuthMenuText.fromJson(json.section('menu')),
      signOutReasons = AuthSignOutReasonsText.fromJson(
        json.section('signOutReasons'),
      );

  static const asset = 'lib/features/auth/config/auth_text.json';

  final AuthSignInText signIn;
  final AuthMenuText menu;
  final AuthSignOutReasonsText signOutReasons;
}
