import 'package:material_ui/material_ui.dart';

/// Shared spacing, radius, icon size, and responsive layout tokens.
abstract final class AppTokens {
  // Spacing scale (4pt base)
  static const double spaceXS = 4;
  static const double spaceSM = 8;
  static const double spaceMD = 16;
  static const double spaceLG = 24;
  static const double spaceXL = 32;

  // Border radii
  static const double radiusSM = 10;
  static const double radiusMD = 14;
  static const double radiusLG = 20;
  static const double radiusPill = 999;

  // Icon sizes
  static const double iconSM = 18;
  static const double iconMD = 22;
  static const double iconLG = 28;

  // Responsive breakpoints
  static const double compactBreakpoint = 600;
  static const double expandedBreakpoint = 1024;
  static const double maxContentWidth = 960;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static bool isMedium(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= compactBreakpoint && width < expandedBreakpoint;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expandedBreakpoint;

  static EdgeInsets pagePadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= expandedBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: spaceXL, vertical: spaceLG);
    }
    if (width >= compactBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: spaceLG, vertical: spaceMD);
    }
    return const EdgeInsets.all(spaceMD);
  }
}
