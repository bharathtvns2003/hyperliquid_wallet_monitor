import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'bloc/alerts/alerts_bloc.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/clock/clock_bloc.dart';
import 'config/wallets.dart';
import 'core/format.dart';
import 'routing/destinations.dart';
import 'routing/router.dart';

class WalletMonitorApp extends StatefulWidget {
  const WalletMonitorApp({
    super.key,
    required this.auth,
    required this.registry,
  });

  final AuthBloc auth;
  final WalletRegistry registry;

  @override
  State<WalletMonitorApp> createState() => _WalletMonitorAppState();
}

class _WalletMonitorAppState extends State<WalletMonitorApp> {
  late final GoRouter _router = buildRouter(widget.auth);
  final _clock = ClockBloc()..add(const ClockStarted());
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    if (!kIsWeb) {
      // Emits the launch link (cold start) and every later link while the
      // app is backgrounded or open. Web uses the browser URL instead.
      _linkSub = AppLinks().uriLinkStream.listen(_onAppLink, onError: (_) {});
    }
  }

  void _onLifecycle(AppLifecycleState state) {
    final session = widget.auth.state.session;
    switch (state) {
      case AppLifecycleState.resumed:
        _clock.add(const ClockStarted());
        session?.resume();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _clock.add(const ClockStopped());
        session?.pause();
      case AppLifecycleState.inactive:
        break; // Transient (e.g. control centre); keep streaming.
    }
  }

  void _onAppLink(Uri uri) {
    final path = pathFromAppLink(uri);
    if (!widget.auth.state.isSignedIn) {
      // The redirect keeps the destination until sign-in completes.
      _router.go(path);
      return;
    }
    final current = _router.routerDelegate.currentConfiguration.uri.path;
    if (current == path) return;
    // Push so Back returns to the screen the user was on (the watchlist on
    // a cold start, since every route is nested under it).
    _router.push(path);
  }

  void _showAlertBanner(List<AlertItem> items) {
    if (items.isEmpty) return;
    final latest = items.first;
    final text = items.length == 1
        ? '${safeText(latest.label)}: ${latest.side.name.toUpperCase()} '
              '${safeText(latest.coin)} worth ${formatUsd(latest.notional)}'
        : '${items.length} new trade alerts';
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: items.length == 1 ? 'View' : 'Inbox',
            onPressed: () {
              final session = widget.auth.state.session;
              if (session == null) return;
              if (items.length == 1) {
                session.alerts.add(AlertMarkedRead(latest.id));
                _router.push('/wallets/${latest.address}');
              } else {
                _router.push('/alerts');
              }
            },
          ),
        ),
      );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _linkSub?.cancel();
    _router.dispose();
    _clock.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: widget.registry,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: widget.auth),
          BlocProvider.value(value: _clock),
        ],
        child: MaterialApp.router(
          title: 'Hyperliquid Wallet Monitor',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messenger,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
            useMaterial3: true,
          ),
          routerConfig: _router,
          builder: (context, child) => _AlertBannerHost(
            onAlerts: _showAlertBanner,
            onSignedOut: () => _messenger.currentState?.clearSnackBars(),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Listens to the signed-in profile's [AlertsBloc] and surfaces each new
/// batch of alerts once. Switching profiles swaps the listened bloc, so a
/// previous profile can never raise a banner.
class _AlertBannerHost extends StatelessWidget {
  const _AlertBannerHost({
    required this.onAlerts,
    required this.onSignedOut,
    required this.child,
  });

  final void Function(List<AlertItem>) onAlerts;
  final VoidCallback onSignedOut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthBloc b) => b.state.session);
    if (session == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onSignedOut());
      return child;
    }
    return BlocListener<AlertsBloc, AlertsState>(
      key: ObjectKey(session),
      bloc: session.alerts,
      listenWhen: (a, b) => b.batchSeq != a.batchSeq,
      listener: (context, s) => onAlerts(s.latestBatch),
      child: child,
    );
  }
}
