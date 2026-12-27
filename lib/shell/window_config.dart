import 'dart:ui';

/// Window sizes and timings. Not design tokens: they describe the window, not
/// the look.
abstract final class WindowConfig {
  static const Size startSize = Size(1280, 800);

  /// Half of a small laptop's screen beside another window, which Windows
  /// wants every app to fit.
  static const Size minSize = Size(500, 500);
  static const String title = 'Konsou';
}
