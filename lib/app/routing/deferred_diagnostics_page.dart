import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/app/config/app_text.dart';
import 'package:wallet_monitor/core/widgets/message_page.dart';
import 'package:wallet_monitor/features/diagnostics/presentation/pages/diagnostics_page.dart'
    deferred as diagnostics;

// Diagnostics is rarely opened, so web downloads its code on first visit.
// On mobile the code is already there and this completes straight away.
class DeferredDiagnosticsPage extends StatefulWidget {
  const DeferredDiagnosticsPage({super.key});

  @override
  State<DeferredDiagnosticsPage> createState() =>
      _DeferredDiagnosticsPageState();
}

class _DeferredDiagnosticsPageState extends State<DeferredDiagnosticsPage> {
  final Future<void> _load = diagnostics.loadLibrary();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _load,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final text = context.appText.errors.pageNotLoaded;
          return MessagePage(title: text.title, message: text.message);
        }
        return diagnostics.DiagnosticsPage();
      },
    );
  }
}
