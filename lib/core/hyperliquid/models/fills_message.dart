import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';

class FillsMessage {
  FillsMessage({
    required this.user,
    required this.isSnapshot,
    required this.fills,
    required this.connectionId,
  });
  final String user;
  final bool isSnapshot;
  final ParsedFills fills;

  final int connectionId; // which connection this snapshot belongs to
}
