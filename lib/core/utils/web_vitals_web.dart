import 'dart:js_interop';

// Filled in by the script in web/index.html.
@JS('__walletMonitorVitals')
external _Vitals? get _vitals;

extension type _Vitals(JSObject _) implements JSObject {
  external double? get fcp;
  external double? get firstFrame;
}

abstract final class WebVitals {
  static int? get firstContentfulPaintMs => _vitals?.fcp?.round();
  static int? get firstFlutterFrameMs => _vitals?.firstFrame?.round();
}
