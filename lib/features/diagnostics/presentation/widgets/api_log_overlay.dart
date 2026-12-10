import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/network/api_log_entry.dart';
import 'package:wallet_monitor/core/network/api_log_store.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/features/diagnostics/presentation/diagnostics_text.dart';

/// Left-edge debug panel of HTTP traffic. Built only when [kDebugMode] is true.
class ApiLogOverlay extends StatefulWidget {
  const ApiLogOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<ApiLogOverlay> createState() => _ApiLogOverlayState();
}

class _ApiLogOverlayState extends State<ApiLogOverlay> {
  static const _panelWidth = 360.0;

  var _open = false;
  var _entries = ApiLogStore.instance.entries;
  int? _expandedId;
  StreamSubscription<List<ApiLogEntry>>? _sub;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      _sub = ApiLogStore.instance.stream.listen((e) {
        if (mounted) setState(() => _entries = e);
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return widget.child;

    final colors = HlColors.of(context);
    final text = context.diagnosticsText.apiLog;

    return Stack(
      children: [
        widget.child,
        if (_open)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: _panelWidth,
            // Follows the finger and closes on a swipe to the left.
            child: Dismissible(
              key: const ValueKey('apiLogPanel'),
              direction: DismissDirection.endToStart,
              resizeDuration: null,
              onDismissed: (_) => setState(() => _open = false),
              child: Material(
                elevation: 8,
                color: colors.bgElevated,
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                text.title,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            TextButton(
                              onPressed: _entries.isEmpty
                                  ? null
                                  : () => ApiLogStore.instance.clear(),
                              child: Text(text.clear),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () => setState(() => _open = false),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: colors.borderMuted),
                      Expanded(
                        child: _entries.isEmpty
                            ? Center(
                                child: Text(
                                  text.empty,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: colors.textTertiary),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 24),
                                itemCount: _entries.length,
                                itemBuilder: (context, i) {
                                  final entry = _entries[i];
                                  return _ApiLogTile(
                                    entry: entry,
                                    expanded: _expandedId == entry.id,
                                    onToggle: () => setState(() {
                                      _expandedId = _expandedId == entry.id
                                          ? null
                                          : entry.id;
                                    }),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: _open ? _panelWidth + 8 : 8,
          bottom: 24,
          child: SafeArea(
            // No tooltip: this overlay lives in MaterialApp.builder, above
            // the navigator Overlay that Tooltip requires.
            child: FloatingActionButton.small(
              heroTag: 'apiLogOverlayFab',
              backgroundColor: colors.bgElevatedHigh,
              foregroundColor: colors.textPrimary,
              onPressed: () => setState(() => _open = !_open),
              child: Badge(
                isLabelVisible: _entries.isNotEmpty,
                label: Text('${_entries.length}'),
                child: Icon(_open ? Icons.chevron_left : Icons.terminal),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ApiLogTile extends StatelessWidget {
  const _ApiLogTile({
    required this.entry,
    required this.expanded,
    required this.onToggle,
  });

  final ApiLogEntry entry;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = HlColors.of(context);
    final text = context.diagnosticsText.apiLog;
    final theme = Theme.of(context);
    final ok =
        entry.statusCode != null &&
        entry.statusCode! >= 200 &&
        entry.statusCode! < 300;
    final statusColor = entry.pending
        ? colors.yellow
        : entry.error != null || !ok
        ? colors.red
        : colors.green;
    final title = entry.pending
        ? text.statusPending(method: entry.method)
        : text.status(method: entry.method, status: entry.statusCode ?? 0);

    return InkWell(
      onTap: onToggle,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.borderMuted)),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                if (entry.durationMs != null)
                  Text(
                    text.duration(n: entry.durationMs!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.textTertiary,
                      fontFamily: 'monospace',
                    ),
                  ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: colors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              entry.url,
              maxLines: expanded ? 8 : 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 10),
              _Section(
                label: text.requestHeaders,
                body: _formatMap(entry.requestHeaders),
              ),
              _Section(label: text.request, body: entry.requestBody ?? '—'),
              if (entry.responseHeaders.isNotEmpty)
                _Section(
                  label: text.responseHeaders,
                  body: _formatMap(entry.responseHeaders),
                ),
              if (entry.responseBody != null)
                _Section(label: text.response, body: entry.responseBody!),
              if (entry.error != null)
                _Section(
                  label: text.error,
                  body: entry.error!,
                  color: colors.red,
                ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatMap(Map<String, String> map) {
    if (map.isEmpty) return '—';
    final keys = map.keys.toList()..sort();
    return keys.map((k) => '$k: ${map[k]}').join('\n');
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.body, this.color});

  final String label;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = HlColors.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color ?? colors.accent,
            ),
          ),
          const SizedBox(height: 2),
          SelectableText(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color ?? colors.textSecondary,
              fontFamily: 'monospace',
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
