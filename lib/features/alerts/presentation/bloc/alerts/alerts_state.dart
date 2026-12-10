part of 'alerts_bloc.dart';

class AlertsState extends Equatable {
  const AlertsState({
    this.rules = const {},
    this.inbox = const [],
    this.latestBatch = const [],
    this.batchSeq = 0,
  });

  final Map<String, AlertRule> rules;

  final List<AlertItem> inbox; // newest first, capped

  // Last batch. batchSeq bumps so the listener fires even if the items match.
  final List<AlertItem> latestBatch;
  final int batchSeq;

  int get unreadCount => inbox.where((a) => !a.read).length;
  AlertRule? ruleFor(String address) => rules[address];

  AlertsState copyWith({
    Map<String, AlertRule>? rules,
    List<AlertItem>? inbox,
    List<AlertItem>? latestBatch,
    int? batchSeq,
  }) => AlertsState(
    rules: rules ?? this.rules,
    inbox: inbox ?? this.inbox,
    latestBatch: latestBatch ?? this.latestBatch,
    batchSeq: batchSeq ?? this.batchSeq,
  );

  @override
  List<Object?> get props => [rules, inbox, batchSeq];
}
