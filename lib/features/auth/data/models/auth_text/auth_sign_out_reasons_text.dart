import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/features/auth/domain/entities/sign_out_reason.dart';

class AuthSignOutReasonsText {
  AuthSignOutReasonsText.fromJson(Json json)
    : signedOut = json.text('signedOut'),
      reset = json.text('reset');

  final String signedOut;
  final String reset;

  String of(SignOutReason r) => switch (r) {
    SignOutReason.signedOut => signedOut,
    SignOutReason.reset => reset,
  };
}
