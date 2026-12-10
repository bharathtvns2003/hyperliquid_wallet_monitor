import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/theme/hl_colors.dart';
import 'package:wallet_monitor/core/widgets/info_banner.dart';
import 'package:wallet_monitor/features/connection/presentation/bloc/connection_bloc.dart';
import 'package:wallet_monitor/features/connection/presentation/connection_text.dart';

class SocketBanner extends StatelessWidget {
  const SocketBanner({super.key});

  @override
  Widget build(BuildContext context) {
    // Skip lastMessageAt / pongs — banner copy only depends on these.
    final s = context.select(
      (ConnectionBloc b) => (
        b.state.socket.status,
        b.state.socket.lastError,
        b.state.socket.serverMessage,
      ),
    );
    final status = s.$1;
    final lastError = s.$2;
    final serverMessage = s.$3;
    switch (status) {
      case SocketStatus.open:
      case SocketStatus.paused:
        return const SizedBox.shrink();
      case SocketStatus.connecting:
        return InfoBanner(
          text: context.connectionText.banner.connecting,
          icon: Icons.sync,
        );
      case SocketStatus.waitingToRetry:
        return InfoBanner(
          text: context.connectionText.banner.disconnected(
            reason: lastError == null
                ? context.connectionText.banner.connectionLost
                : context.coreText.socket.of(
                    lastError,
                    serverMessage: serverMessage,
                  ),
          ),
          icon: Icons.cloud_off,
          color: HlColors.of(context).red,
        );
      case SocketStatus.offline:
        return InfoBanner(
          text: context.connectionText.banner.offline,
          icon: Icons.wifi_off,
          color: HlColors.of(context).red,
        );
    }
  }
}
