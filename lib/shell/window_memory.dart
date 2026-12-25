import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';

import 'placement.dart';

/// Window size and position saved between runs.
class WindowMemory {
  const WindowMemory({
    required this.size,
    required this.position,
    required this.maximized,
    this.scale,
  });

  /// [rect] in screen pixels, on a screen with this [scale].
  WindowMemory.ofPixels(
    PixelRect rect,
    double this.scale, {
    required this.maximized,
  }) : size = Size(rect.width / scale, rect.height / scale),
       position = Offset(rect.left / scale, rect.top / scale);

  final Size size;
  final Offset position;
  final bool maximized;

  /// Pixels to one unit of [size] and [position]. Null in a place saved before
  /// this was kept.
  final double? scale;

  /// The place in screen pixels, with [unknown] for a [scale] not kept.
  PixelRect toPixels(double unknown) {
    final by = scale ?? unknown;
    return PixelRect(
      (position.dx * by).round(),
      (position.dy * by).round(),
      ((position.dx + size.width) * by).round(),
      ((position.dy + size.height) * by).round(),
    );
  }

  static const _w = 'window.width';
  static const _h = 'window.height';
  static const _x = 'window.x';
  static const _y = 'window.y';
  static const _max = 'window.maximized';
  static const _s = 'window.scale';

  /// Null when nothing usable is saved. A damaged preferences file or a value
  /// of the wrong type also gives null: the window then opens at its default
  /// size, instead of the app failing before it shows anything.
  static Future<WindowMemory?> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final w = p.getDouble(_w);
      final h = p.getDouble(_h);
      final x = p.getDouble(_x);
      final y = p.getDouble(_y);
      if (w == null || h == null || x == null || y == null) return null;
      // Ignore a saved size that cannot be a real window.
      if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0) return null;
      if (!x.isFinite || !y.isFinite) return null;
      final scale = p.getDouble(_s);
      return WindowMemory(
        size: Size(w, h),
        position: Offset(x, y),
        maximized: p.getBool(_max) ?? false,
        scale: scale != null && scale.isFinite && scale > 0 ? scale : null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_w, size.width);
    await p.setDouble(_h, size.height);
    await p.setDouble(_x, position.dx);
    await p.setDouble(_y, position.dy);
    await p.setBool(_max, maximized);
    if (scale case final scale?) await p.setDouble(_s, scale);
  }
}
