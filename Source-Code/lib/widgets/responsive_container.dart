import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Centers page content and applies adaptive padding across phone, tablet, and web widths.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppTokens.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? AppTokens.pagePadding(context),
          child: child,
        ),
      ),
    );
  }
}
