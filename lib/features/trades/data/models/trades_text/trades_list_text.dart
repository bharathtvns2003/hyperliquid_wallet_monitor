import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class TradesListText {
  TradesListText.fromJson(Json json)
    : _fillSize = json.text('fillSize'),
      noMatches = json.text('noMatches'),
      noFills = json.text('noFills'),
      nothingToShow = json.text('nothingToShow'),
      _newTradesOne = json.section('newTrades').text('one'),
      _newTradesOther = json.section('newTrades').text('other'),
      _historyFailed = json.text('historyFailed'),
      _refreshFailed = json.text('refreshFailed'),
      _gap = json.text('gap'),
      _rateLimited = json.text('rateLimited'),
      _malformedOne = json.section('malformed').text('one'),
      _malformedOther = json.section('malformed').text('other'),
      _startOfHistory = json.text('startOfHistory'),
      _atCapacity = json.text('atCapacity'),
      loadOlder = json.text('loadOlder');

  final String _fillSize;
  final String noMatches;
  final String noFills;
  final String nothingToShow;
  final String _newTradesOne;
  final String _newTradesOther;
  final String _historyFailed;
  final String _refreshFailed;
  final String _gap;
  final String _rateLimited;
  final String _malformedOne;
  final String _malformedOther;
  final String _startOfHistory;
  final String _atCapacity;
  final String loadOlder;

  String fillSize({required String sz, required String px}) =>
      _fillSize.fill({'sz': sz, 'px': px});

  String newTrades({required int n}) =>
      (n == 1 ? _newTradesOne : _newTradesOther).fill({'n': n});

  String historyFailed({required String error}) =>
      _historyFailed.fill({'error': error});

  String refreshFailed({required String error}) =>
      _refreshFailed.fill({'error': error});

  String gap({
    required String from,
    required String to,
    required String reason,
  }) => _gap.fill({'from': from, 'to': to, 'reason': reason});

  String rateLimited({required int secs}) => _rateLimited.fill({'secs': secs});

  String malformed({required int n}) =>
      (n == 1 ? _malformedOne : _malformedOther).fill({'n': n});

  String startOfHistory({required int n}) => _startOfHistory.fill({'n': n});

  String atCapacity({required int n}) => _atCapacity.fill({'n': n});
}
