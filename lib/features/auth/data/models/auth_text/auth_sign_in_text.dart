import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AuthSignInText {
  AuthSignInText.fromJson(Json json)
    : title = json.text('title'),
      appName = json.text('appName'),
      intro = json.text('intro'),
      continueToLink = json.text('continueToLink'),
      cancel = json.text('cancel'),
      _continueAs = json.text('continueAs');

  final String title;
  final String appName;
  final String intro;
  final String continueToLink;
  final String cancel;
  final String _continueAs;

  String continueAs({required String name}) => _continueAs.fill({'name': name});
}
