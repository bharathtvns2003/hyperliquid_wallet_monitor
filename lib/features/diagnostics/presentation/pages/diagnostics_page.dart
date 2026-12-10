import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/hyperliquid/rate_limiter.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/core/utils/frame_stats.dart';
import 'package:wallet_monitor/core/utils/perf_log.dart';
import 'package:wallet_monitor/core/utils/web_vitals.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';
import 'package:wallet_monitor/features/alerts/data/repositories/alerts_repository.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/diagnostics/presentation/diagnostics_text.dart';
import 'package:wallet_monitor/features/trades/presentation/providers/wallet_feeds.dart';

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  @override
  Widget build(BuildContext context) {
    final s = context.read<ConnectionBloc>().state.socket;
    final profile = context.read<AuthBloc>().state.profile;
    final limiter = context.read<RateLimiter>();
    final alerts = context.read<AlertsRepository>();
    final feeds = context.read<WalletFeeds>().all.map((c) => c.repository);
    final theme = Theme.of(context).textTheme;
    final mono = theme.bodySmall?.copyWith(fontFamily: 'monospace');
    final text = context.diagnosticsText;
    final core = context.coreText;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.diagnosticsText.title),
        actions: [
          IconButton(
            tooltip: context.diagnosticsText.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentWidth(
          maxWidth: ContentWidth.wide,
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              Text(
                context.diagnosticsText.profile(
                  name: profile?.name ?? text.noCheckpoint,
                ),
              ),
              Text(
                s.lastError == null
                    ? context.diagnosticsText.socket(status: s.status.name)
                    : context.diagnosticsText.socketWithError(
                        status: s.status.name,
                        error: core.socket.of(
                          s.lastError!,
                          serverMessage: s.serverMessage,
                        ),
                      ),
              ),
              if (s.lastMessageAt != null)
                Text(
                  context.diagnosticsText.lastFrame(
                    ago: core.relativeTime.since(
                      s.lastMessageAt!.millisecondsSinceEpoch,
                    ),
                  ),
                ),
              Text(
                context.diagnosticsText.restWeight(
                  used: limiter.usedLastMinute,
                  budget: limiter.budgetPerMinute,
                ),
              ),
              const Divider(),
              for (final feed in feeds) ...[
                Text(feed.wallet.label, style: theme.titleSmall),
                Text(
                  context.diagnosticsText.feedLine(
                    retained: feed.current.fills.length,
                    history: feed.current.historyStatus.name,
                    sync: feed.current.syncStatus.name,
                    gaps: feed.current.gaps.length,
                    reachedStart: feed.current.reachedStart,
                    historyMs:
                        feed.timings.historyNetworkMs?.toString() ??
                        text.noCheckpoint,
                    parseMs:
                        feed.timings.historyParseMs?.toString() ??
                        text.noCheckpoint,
                    malformed: feed.current.malformedCount,
                    checkpoint: _ckpt(
                      text,
                      alerts.checkpointFor(feed.wallet.address)?.time,
                    ),
                    keysAtTime:
                        alerts
                            .checkpointFor(feed.wallet.address)
                            ?.keys
                            .length ??
                        0,
                  ),
                  style: mono,
                ),
                const SizedBox(height: 8),
              ],
              const Divider(),
              Text(text.performance.title, style: theme.titleSmall),
              Text(
                text.performance.frames(
                  frames: FrameStats.frames,
                  hz: FrameStats.refreshRate.round(),
                  budgetMs: (FrameStats.budget.inMicroseconds / 1000)
                      .toStringAsFixed(1),
                  slow: FrameStats.slowFrames,
                  over60Hz: FrameStats.over60HzFrames,
                ),
                style: mono,
              ),
              Text(
                text.performance.worstFrame(
                  buildMs: FrameStats.worstBuild.inMilliseconds,
                  rasterMs: FrameStats.worstRaster.inMilliseconds,
                ),
                style: mono,
              ),
              if (WebVitals.firstContentfulPaintMs case final ms?)
                Text(text.performance.webFcp(ms: ms), style: mono),
              if (WebVitals.firstFlutterFrameMs case final ms?)
                Text(text.performance.webFirstFrame(ms: ms), style: mono),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(FrameStats.reset),
                  child: Text(text.performance.resetFrames),
                ),
              ),
              const Divider(),
              Text(
                context.diagnosticsText.timings.title,
                style: theme.titleSmall,
              ),
              if (PerfLog.entries.isEmpty)
                Text(context.diagnosticsText.timings.empty),
              for (final e in PerfLog.entries)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    context.diagnosticsText.timings.entry(
                      label: e.label,
                      detail: e.detail,
                    ),
                    style: mono,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _ckpt(DiagnosticsTextConfig text, int? t) =>
      t == null || t == 0 ? text.noCheckpoint : formatFillTime(t);
}
