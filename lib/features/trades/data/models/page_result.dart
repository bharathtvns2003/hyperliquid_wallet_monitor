import 'package:wallet_monitor/core/hyperliquid/entities/fill.dart';

// What a run of userFillsByTime pages returned.
class PageResult {
  const PageResult(
    this.fills,
    this.rawOldest,
    this.reachedTime, {
    required this.complete,
    required this.malformed,
  });

  final List<Fill> fills;
  final int? rawOldest;
  final int? reachedTime; // newest time seen, where paging stopped
  final bool complete; // reached `end` within the page budget
  final int malformed;
}
