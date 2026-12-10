import 'dart:ui' show FrameTiming, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

// Build and raster times for every frame the engine reports. A frame is slow
// when either phase misses the display's frame budget (8.3ms at 120Hz), the
// same rule DevTools uses. Frames over the 60Hz budget are counted too, so
// results compare across devices.
abstract final class FrameStats {
  static const Duration budget60Hz = Duration(microseconds: 16667);

  // Slow frames logged to the console after each reset. Enough to see a
  // pattern without flooding logcat during a long run.
  static const int _maxLogged = 40;

  static int frames = 0;
  static int slowFrames = 0;
  static int over60HzFrames = 0;
  static Duration worstBuild = Duration.zero;
  static Duration worstRaster = Duration.zero;
  static bool _started = false;
  static int _logged = 0;

  static double get refreshRate {
    final views = PlatformDispatcher.instance.views;
    final hz = views.isEmpty ? 0.0 : views.first.display.refreshRate;
    return hz >= 30 ? hz : 60;
  }

  static Duration get budget => Duration(
    microseconds: (Duration.microsecondsPerSecond / refreshRate).round(),
  );

  static void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_record);
  }

  static void reset() {
    frames = 0;
    slowFrames = 0;
    over60HzFrames = 0;
    worstBuild = Duration.zero;
    worstRaster = Duration.zero;
    _logged = 0;
  }

  static void _record(List<FrameTiming> timings) {
    final limit = budget;
    for (final t in timings) {
      frames++;
      final build = t.buildDuration;
      final raster = t.rasterDuration;
      if (build > budget60Hz || raster > budget60Hz) over60HzFrames++;
      if (build > limit || raster > limit) {
        slowFrames++;
        if (_logged < _maxLogged) {
          _logged++;
          debugPrint(
            '[frame] slow #${t.frameNumber}: '
            'build ${_ms(build)}ms, raster ${_ms(raster)}ms, '
            'budget ${_ms(limit)}ms',
          );
        }
      }
      if (build > worstBuild) worstBuild = build;
      if (raster > worstRaster) worstRaster = raster;
    }
  }

  static String _ms(Duration d) => (d.inMicroseconds / 1000).toStringAsFixed(1);
}
