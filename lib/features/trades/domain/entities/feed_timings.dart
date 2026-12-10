// How long the last history load took. Diagnostics only.
class FeedTimings {
  const FeedTimings({
    this.historyNetworkMs,
    this.historyParseMs,
    this.historyAppliedAtMs,
  });

  final int? historyNetworkMs;
  final int? historyParseMs;
  final int? historyAppliedAtMs; // epoch ms when the rows were merged in
}
