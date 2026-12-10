import 'package:wallet_monitor/core/hyperliquid/models/parsed_fills.dart';

class FetchResult {
  FetchResult(this.fills, {required this.networkMs, required this.parseMs});
  final ParsedFills fills;

  final int networkMs;
  final int parseMs;
}
