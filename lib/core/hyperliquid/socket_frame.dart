import 'dart:convert';

import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';
import 'package:wallet_monitor/core/utils/format.dart';

// Frames at least this big go through compute(): another isolate on mobile.
// Web has no isolates, so there they are still decoded on the main thread.
const int kSocketIsolateBytes = 32 * 1024;

// One decoded socket frame. [decode] is a static so it can run in an isolate.
class SocketFrame {
  const SocketFrame({
    required this.channel,
    this.user,
    this.isSnapshot = false,
    this.fills,
    this.serverMessage,
  });

  final String channel;
  final String? user;
  final bool isSnapshot;
  final ParsedFills? fills;
  final String? serverMessage;

  static SocketFrame? decode(String data) {
    Object? msg;
    try {
      msg = jsonDecode(data);
    } catch (_) {
      return null;
    }
    if (msg is! Map) return null;
    final channel = msg['channel'];
    if (channel is! String) return null;
    final payload = msg['data'];
    switch (channel) {
      case 'userFills':
        if (payload is! Map) return null;
        final user = payload['user'];
        if (user is! String) return null;
        final ParsedFills fills;
        try {
          fills = ParsedFills.parse(payload['fills']);
        } on FormatException {
          return null;
        }
        return SocketFrame(
          channel: channel,
          user: user.toLowerCase(),
          isSnapshot: payload['isSnapshot'] == true,
          fills: fills,
        );
      case 'error':
        return SocketFrame(
          channel: channel,
          serverMessage: payload is String
              ? visibleText(payload, maxLength: 200)
              : null,
        );
      default:
        return SocketFrame(channel: channel);
    }
  }
}
