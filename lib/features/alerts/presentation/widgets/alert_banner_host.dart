import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/features/alerts/presentation/bloc/alerts/alerts_bloc.dart';

// One banner per new batch. A profile switch hands in a different bloc.
class AlertBannerHost extends StatelessWidget {
  const AlertBannerHost({
    super.key,
    required this.alerts,
    required this.onAlerts,
    required this.onSignedOut,
    required this.child,
  });

  final AlertsBloc? alerts; // null when signed out
  final void Function(List<AlertItem>) onAlerts;
  final VoidCallback onSignedOut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bloc = alerts;
    if (bloc == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onSignedOut());
      return child;
    }
    return BlocListener<AlertsBloc, AlertsState>(
      key: ObjectKey(bloc),
      bloc: bloc,
      listenWhen: (a, b) => b.batchSeq != a.batchSeq,
      listener: (context, s) => onAlerts(s.latestBatch),
      child: child,
    );
  }
}
