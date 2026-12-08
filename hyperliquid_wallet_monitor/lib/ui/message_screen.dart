import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen message with a route back to the watchlist.
class MessageScreen extends StatelessWidget {
  const MessageScreen({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Back to watchlist'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
