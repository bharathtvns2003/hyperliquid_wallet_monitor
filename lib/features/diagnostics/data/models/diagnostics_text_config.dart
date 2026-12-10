import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';
import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_api_log_text.dart';
import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_performance_text.dart';
import 'package:wallet_monitor/features/diagnostics/data/models/diagnostics_text/diagnostics_timings_text.dart';

// Parsed from diagnostics_text.json. Keys must match the JSON.
class DiagnosticsTextConfig {
  DiagnosticsTextConfig.fromJson(Json json)
    : title = json.text('title'),
      refresh = json.text('refresh'),
      _profile = json.text('profile'),
      _lastFrame = json.text('lastFrame'),
      _restWeight = json.text('restWeight'),
      noCheckpoint = json.text('noCheckpoint'),
      timings = DiagnosticsTimingsText.fromJson(json.section('timings')),
      _socket = json.text('socket'),
      _socketWithError = json.text('socketWithError'),
      _feedLine = json.text('feedLine'),
      performance = DiagnosticsPerformanceText.fromJson(
        json.section('performance'),
      ),
      apiLog = DiagnosticsApiLogText.fromJson(json.section('apiLog'));

  static const asset = 'lib/features/diagnostics/config/diagnostics_text.json';

  final String title;
  final String refresh;
  final String _profile;
  final String _lastFrame;
  final String _restWeight;
  final String noCheckpoint;
  final DiagnosticsTimingsText timings;
  final String _socket;
  final String _socketWithError;
  final String _feedLine;
  final DiagnosticsPerformanceText performance;
  final DiagnosticsApiLogText apiLog;

  String profile({required String name}) => _profile.fill({'name': name});

  String lastFrame({required String ago}) => _lastFrame.fill({'ago': ago});

  String restWeight({required int used, required int budget}) =>
      _restWeight.fill({'used': used, 'budget': budget});

  String socket({required String status}) => _socket.fill({'status': status});

  String socketWithError({required String status, required String error}) =>
      _socketWithError.fill({'status': status, 'error': error});

  String feedLine({
    required int retained,
    required String history,
    required String sync,
    required int gaps,
    required bool reachedStart,
    required String historyMs,
    required String parseMs,
    required int malformed,
    required String checkpoint,
    required int keysAtTime,
  }) => _feedLine.fill({
    'retained': retained,
    'history': history,
    'sync': sync,
    'gaps': gaps,
    'reachedStart': reachedStart,
    'historyMs': historyMs,
    'parseMs': parseMs,
    'malformed': malformed,
    'checkpoint': checkpoint,
    'keysAtTime': keysAtTime,
  });
}
