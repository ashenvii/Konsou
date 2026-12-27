import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

import '../components/measure_text.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'window_config.dart';

/// Where the search field stands in the title bar, and the panel under it: in
/// the window's middle, or in a narrow window between the name and the keys at
/// the right.
class TitleBarRoom {
  const TitleBarRoom._(this.width, this._nameEnd);

  /// For a window [width] wide.
  factory TitleBarRoom.of(BuildContext context, double width) =>
      TitleBarRoom._(width, getNameWidth(context) + _cloudEnd);

  final double width;
  final double _nameEnd;

  /// How wide the wordmark is.
  static double getNameWidth(BuildContext context) => measureText(
    WindowConfig.title,
    AppText.heading,
    textScaler: MediaQuery.textScalerOf(context),
  ).width;

  // the rail's icon before the name, and the sync cloud after it
  static const _cloudEnd =
      Tokens.railWidth + Tokens.space1 + Tokens.barHeight + Tokens.space1;

  // Support and the three window buttons
  static const _keys = 4 * Tokens.windowButtonWidth;

  // the least width a row of the results reads well at
  static const _leastPanel = 480.0;

  bool get _isNarrow => width - 2 * _keys < _leastPanel;

  double get _endOfField => width - _keys - Tokens.space2;

  /// The field while it is closed.
  ({double left, double width}) get closed {
    final middle = (width - Tokens.quickSearchWidth) / 2;
    if (middle >= _nameEnd && middle + Tokens.quickSearchWidth <= _endOfField) {
      return (left: middle, width: Tokens.quickSearchWidth);
    }
    final room = max(Tokens.touchTarget, _endOfField - _nameEnd);
    return (
      left: min(_nameEnd, max(0, _endOfField - room)),
      width: min(room, Tokens.quickSearchWidth),
    );
  }

  /// The field while it is open, over the panel's top. In a narrow window it
  /// lies over the name.
  ({double left, double width}) get open =>
      _isNarrow ? (left: panel.left, width: _endOfField - panel.left) : panel;

  /// The results under the open field.
  ({double left, double width}) get panel {
    final room = _isNarrow
        ? width - 2 * Tokens.space2
        : min(Tokens.quickPanelWidth, width - 2 * _keys);
    return (left: (width - room) / 2, width: room);
  }
}
