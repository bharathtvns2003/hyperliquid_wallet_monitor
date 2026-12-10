import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class TradesTimingsText {
  TradesTimingsText.fromJson(Json json)
    : _firstRowLabel = json.text('firstRowLabel'),
      _firstRowFromMemory = json.text('firstRowFromMemory'),
      _firstRowFromApi = json.text('firstRowFromApi'),
      _historyRowsLabel = json.text('historyRowsLabel'),
      _historyRows = json.text('historyRows');

  final String _firstRowLabel;
  final String _firstRowFromMemory;
  final String _firstRowFromApi;
  final String _historyRowsLabel;
  final String _historyRows;

  String firstRowLabel({required String wallet}) =>
      _firstRowLabel.fill({'wallet': wallet});

  String firstRowFromMemory({required int total}) =>
      _firstRowFromMemory.fill({'total': total});

  String firstRowFromApi({
    required int total,
    required int api,
    required int parse,
    required int render,
  }) => _firstRowFromApi.fill({
    'total': total,
    'api': api,
    'parse': parse,
    'render': render,
  });

  String historyRowsLabel({required String wallet}) =>
      _historyRowsLabel.fill({'wallet': wallet});

  String historyRows({
    required int total,
    required int api,
    required int parse,
    required int render,
    required int fills,
  }) => _historyRows.fill({
    'total': total,
    'api': api,
    'parse': parse,
    'render': render,
    'fills': fills,
  });
}
