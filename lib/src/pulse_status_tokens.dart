import 'package:flutter/material.dart';

/// Semantic status accents for `PulseNoticeBanner`.
///
/// Material's [ColorScheme] has no "success" or "warning" role — only
/// `primary`/`secondary`/`tertiary`/`error` — so these two hues are kit-level
/// design tokens rather than widget literals. Widget code reads them through
/// [_NoticePalette.forSeverity], which still takes ambient `ColorScheme` values
/// (surfaces, borders, foreground) from `Theme.of(context)`.
@immutable
class PulseStatusTokens {
  const PulseStatusTokens._();

  /// Success green for light surfaces.
  static const Color successLight = Color(0xFF15803D);

  /// Success green for dark surfaces.
  static const Color successDark = Color(0xFF4ADE80);

  /// Warning amber for light surfaces.
  static const Color warningLight = Color(0xFFB45309);

  /// Warning amber for dark surfaces.
  static const Color warningDark = Color(0xFFFBBF24);

  /// The success accent for [brightness].
  static Color success(Brightness brightness) =>
      brightness == Brightness.dark ? successDark : successLight;

  /// The warning accent for [brightness].
  static Color warning(Brightness brightness) =>
      brightness == Brightness.dark ? warningDark : warningLight;
}
