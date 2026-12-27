import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// The space around a page's top row. The top matches the rail's, so the row
/// starts level with the rail's first icon. Content below the row keeps the
/// same sides; a scroll view takes them as its own padding, so its scrollbar
/// can sit against the window's edge.
abstract final class PageFrame {
  /// The gap between a page and the rail, the window's other edges, and the
  /// back button's top.
  static const edge = Tokens.space4;

  static const top = EdgeInsets.fromLTRB(
    edge,
    Tokens.space2,
    edge,
    Tokens.space4,
  );

  static const content = EdgeInsets.fromLTRB(edge, 0, edge, Tokens.space5);
}
