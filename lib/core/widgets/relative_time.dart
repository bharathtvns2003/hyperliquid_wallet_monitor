import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/clock/clock_bloc.dart';
import 'package:wallet_monitor/core/config/core_text.dart';

class RelativeTime extends StatelessWidget {
  const RelativeTime(this.ms, {super.key, this.prefix = '', this.style});
  final int ms;
  final String prefix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final now = context.watch<ClockBloc>().state.now;
    return Text(
      '$prefix${context.coreText.relativeTime.since(ms, now: now)}',
      style: style,
      maxLines: 1,
    );
  }
}
