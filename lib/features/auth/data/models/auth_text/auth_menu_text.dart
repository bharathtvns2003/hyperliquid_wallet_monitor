import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AuthMenuText {
  AuthMenuText.fromJson(Json json)
    : tooltip = json.text('tooltip'),
      _signedInAs = json.text('signedInAs'),
      diagnostics = json.text('diagnostics'),
      switchProfile = json.text('switchProfile'),
      resetSession = json.text('resetSession'),
      noName = json.text('noName');

  final String tooltip;
  final String _signedInAs;
  final String diagnostics;
  final String switchProfile;
  final String resetSession;
  final String noName;

  String signedInAs({required String name}) => _signedInAs.fill({'name': name});
}
