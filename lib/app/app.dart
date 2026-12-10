import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/config/app_texts.dart';
import 'package:wallet_monitor/app/routing/destinations.dart';
import 'package:wallet_monitor/app/routing/router.dart';
import 'package:wallet_monitor/app/session/bloc/session_bloc.dart';
import 'package:wallet_monitor/app/theme/app_theme.dart';
import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/config/wallet_registry.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/core/utils/format.dart';
import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';
import 'package:wallet_monitor/features/alerts/presentation/widgets/alert_banner_host.dart';
import 'package:wallet_monitor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_monitor/features/diagnostics/presentation/widgets/api_log_overlay.dart';

class WalletMonitorApp extends StatefulWidget {
  const WalletMonitorApp({
    super.key,
    required this.auth,
    required this.sessions,
    required this.registry,
    required this.storage,
    required this.texts,
  });

  final AuthBloc auth;
  final SessionBloc sessions;
  final WalletRegistry registry;
  final AppStorage storage;
  final AppTexts texts;

  @override
  State<WalletMonitorApp> createState() => _WalletMonitorAppState();
}

class _WalletMonitorAppState extends State<WalletMonitorApp> {
  late final RouterAuthRefresh _authRefresh = RouterAuthRefresh(widget.auth);
  late final GoRouter _router = buildRouter(
    widget.auth,
    refreshListenable: _authRefresh,
    initialLocation: initialAppLocation(
      isWeb: kIsWeb,
      signedIn: widget.auth.state.isSignedIn,
      savedPath: widget.storage.getString(AppStorage.lastPathKey),
    ),
  );
  final _clock = ClockBloc()..add(const ClockStarted());
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    Navigation.attach(_router);
    _router.routerDelegate.addListener(_persistRoute);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    if (!kIsWeb) {
      // Emits the launch link (cold start) and every later link while the
      // app is backgrounded or open. Web uses the browser URL instead.
      _linkSub = AppLinks().uriLinkStream.listen(_onAppLink, onError: (_) {});
    }
  }

  void _persistRoute() {
    final path = restorablePath(
      _router.routerDelegate.currentConfiguration.uri.path,
    );
    if (path == null) return;
    unawaited(widget.storage.setString(AppStorage.lastPathKey, path));
  }

  void _onLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _clock.add(const ClockStarted());
        widget.sessions.add(const SessionResumed());
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _clock.add(const ClockStopped());
        widget.sessions.add(const SessionPaused());
      case AppLifecycleState.inactive:
        break; // Transient (e.g. control centre); keep streaming.
    }
  }

  void _onAppLink(Uri uri) {
    final path = pathFromAppLink(uri);
    if (!widget.auth.state.isSignedIn) {
      // Wallet paths stay in ?from= until sign-in. /link-error is public.
      Navigation.pushReplacement(path);
      return;
    }
    if (Navigation.currentPath == path) return;
    // Push so Back returns to the screen the user was on (the watchlist on
    // a cold start, since every route is nested under it).
    Navigation.push(path);
  }

  void _showAlertBanner(List<AlertItem> items) {
    if (!widget.auth.state.isSignedIn || items.isEmpty) return;
    final latest = items.first;
    final banner = widget.texts.app.alertBanner;
    final text = items.length == 1
        ? banner.single(
            label: safeText(latest.label),
            side: latest.side.name.toUpperCase(),
            coin: safeText(latest.coin),
            usd: formatUsd(latest.notional),
          )
        : banner.many(n: items.length);
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: items.length == 1 ? banner.view : banner.inbox,
            onPressed: () {
              if (!widget.auth.state.isSignedIn) return;
              final session = widget.sessions.state.session;
              if (session == null || session.isClosed) return;
              if (items.length == 1) {
                session.alerts.add(AlertMarkedRead(latest.id));
                Navigation.push(AppRoutes.wallet(latest.address));
              } else {
                Navigation.push(AppRoutes.alerts);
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
    _router.routerDelegate.removeListener(_persistRoute);
    Navigation.detach();
    _router.dispose();
    _authRefresh.dispose();
    _clock.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.texts.provide(
      child: RepositoryProvider.value(
        value: widget.registry,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: widget.auth),
            BlocProvider.value(value: widget.sessions),
            BlocProvider.value(value: _clock),
          ],
          child: MaterialApp.router(
            title: widget.texts.app.title,
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messenger,
            theme: AppTheme.dark,
            routerConfig: _router,
            builder: (context, child) {
              final signedIn = context.select(
                (AuthBloc b) => b.state.isSignedIn,
              );
              final alerts = context.select(
                (SessionBloc b) => b.state.session?.alerts,
              );
              return ApiLogOverlay(
                child: AlertBannerHost(
                  // Auth flips before SessionBloc finishes closing. Hide the
                  // previous profile's banners as soon as we are signed out.
                  alerts: signedIn ? alerts : null,
                  onAlerts: _showAlertBanner,
                  onSignedOut: () => _messenger.currentState?.clearSnackBars(),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
