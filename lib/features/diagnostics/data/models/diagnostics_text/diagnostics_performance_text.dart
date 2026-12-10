import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class DiagnosticsPerformanceText {
  DiagnosticsPerformanceText.fromJson(Json json)
    : title = json.text('title'),
      _frames = json.text('frames'),
      _worstFrame = json.text('worstFrame'),
      resetFrames = json.text('resetFrames'),
      _webFcp = json.text('webFcp'),
      _webFirstFrame = json.text('webFirstFrame');

  final String title;
  final String _frames;
  final String _worstFrame;
  final String resetFrames;
  final String _webFcp;
  final String _webFirstFrame;

  String frames({required int frames, required int slow}) =>
      _frames.fill({'frames': frames, 'slow': slow});

  String worstFrame({required int buildMs, required int rasterMs}) =>
      _worstFrame.fill({'buildMs': buildMs, 'rasterMs': rasterMs});

  String webFcp({required int ms}) => _webFcp.fill({'ms': ms});

  String webFirstFrame({required int ms}) => _webFirstFrame.fill({'ms': ms});
}
