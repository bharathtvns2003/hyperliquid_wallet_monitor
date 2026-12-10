import 'package:material_ui/material_ui.dart';

/// Keeps page content from stretching across wide desktop / web viewports.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = page,
    this.alignment = Alignment.topCenter,
    this.padding = EdgeInsets.zero,
  });

  static const double narrow = 480;
  static const double page = 840;
  static const double wide = 960;

  final Widget child;
  final double maxWidth;
  final Alignment alignment;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
