import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/alerts/alerts_bloc.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/connection/connection_bloc.dart';
import '../session/monitor_session.dart';

/// Provides the signed-in profile's session-scoped blocs to [builder].
///
/// Renders an empty scaffold while signed out (e.g. the frame in which a
/// sign-out takes effect, before the router leaves this screen), so a
/// screen can never show or act on another profile's state.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key, required this.builder});

  final Widget Function(BuildContext context, MonitorSession session) builder;

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthBloc b) => b.state.session);
    if (session == null || session.isClosed) return const Scaffold();
    return RepositoryProvider.value(
      key: ObjectKey(session),
      value: session,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AlertsBloc>.value(value: session.alerts),
          BlocProvider<ConnectionBloc>.value(value: session.connection),
        ],
        child: Builder(builder: (context) => builder(context, session)),
      ),
    );
  }
}
