import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class CoreRelativeTimeText {
  CoreRelativeTimeText.fromJson(Json json)
    : justNow = json.text('justNow'),
      _secondsAgo = json.text('secondsAgo'),
      _minutesAgo = json.text('minutesAgo'),
      _hoursAgo = json.text('hoursAgo'),
      _daysAgo = json.text('daysAgo');

  final String justNow;
  final String _secondsAgo;
  final String _minutesAgo;
  final String _hoursAgo;
  final String _daysAgo;

  String secondsAgo({required int n}) => _secondsAgo.fill({'n': n});

  String minutesAgo({required int n}) => _minutesAgo.fill({'n': n});

  String hoursAgo({required int n}) => _hoursAgo.fill({'n': n});

  String daysAgo({required int n}) => _daysAgo.fill({'n': n});

  String since(int ms, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(ms),
    );
    if (diff.inSeconds < 5) return justNow;
    if (diff.inSeconds < 60) return secondsAgo(n: diff.inSeconds);
    if (diff.inMinutes < 60) return minutesAgo(n: diff.inMinutes);
    if (diff.inHours < 48) return hoursAgo(n: diff.inHours);
    return daysAgo(n: diff.inDays);
  }
}
