import 'package:material_ui/material_ui.dart';

import 'package:wallet_monitor/core/config/core_text.dart';
import 'package:wallet_monitor/core/routing/app_routes.dart';
import 'package:wallet_monitor/core/routing/navigation.dart';
import 'package:wallet_monitor/core/widgets/content_width.dart';

class MessagePage extends StatelessWidget {
  const MessagePage({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ContentWidth(
          maxWidth: ContentWidth.narrow,
          padding: const EdgeInsets.all(24),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                // Home redirects to sign-in when signed out.
                onPressed: () => Navigation.pushReplacement(AppRoutes.home),
                child: Text(context.coreText.common.backToWatchlist),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
