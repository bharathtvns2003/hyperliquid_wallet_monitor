import 'package:flutter/scheduler.dart';

// Build and raster times for every frame the engine reports. A frame is slow
// when either phase blows the 60Hz budget, the same rule DevTools uses.
abstract final class FrameStats {
  static const Duration budget = Duration(microseconds: 16667);

  static int frames = 0;
  static int slowFrames = 0;
  static Duration worstBuild = Duration.zero;
  static Duration worstRaster = Duration.zero;
  static bool _started = false;

  static void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_record);
  }

  static void reset() {
    frames = 0;
    slowFrames = 0;
    worstBuild = Duration.zero;
    worstRaster = Duration.zero;
  }

  static void _record(List<FrameTiming> timings) {
    for (final t in timings) {
      frames++;
      final build = t.buildDuration;
      final raster = t.rasterDuration;
      if (build > budget || raster > budget) slowFrames++;
      if (build > worstBuild) worstBuild = build;
      if (raster > worstRaster) worstRaster = raster;
    }
  }
}
