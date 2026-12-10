import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class ConnectionBadgeText {
  ConnectionBadgeText.fromJson(Json json)
    : liveRecovering = json.text('liveRecovering'),
      liveGap = json.text('liveGap'),
      live = json.text('live'),
      subscribing = json.text('subscribing'),
      subscriptionFailed = json.text('subscriptionFailed'),
      connecting = json.text('connecting'),
      _reconnectingIn = json.text('reconnectingIn'),
      reconnecting = json.text('reconnecting'),
      offline = json.text('offline'),
      paused = json.text('paused');

  final String liveRecovering;
  final String liveGap;
  final String live;
  final String subscribing;
  final String subscriptionFailed;
  final String connecting;
  final String _reconnectingIn;
  final String reconnecting;
  final String offline;
  final String paused;

  String reconnectingIn({required int secs}) =>
      _reconnectingIn.fill({'secs': secs});
}
