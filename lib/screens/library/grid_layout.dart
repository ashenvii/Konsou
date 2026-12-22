import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'library_grid_card.dart';

/// How many cards go across the Library's grid and how big each one is: on
/// Auto as many as fit at the narrowest card (narrower in a window under
/// [Tokens.narrowWindowWidth], so two fit across a small phone), else
/// Display's Card size count at any width, with a gap between, sharing the
/// width.
class GridLayout {
  const GridLayout({
    required this.columns,
    required this.cardWidth,
    required this.cardHeight,
  });

  final int columns;
  final double cardWidth;
  final double cardHeight;

  // closer across than down, so a row of covers reads as one line
  static const columnGap = Tokens.space3;
  static const rowGap = Tokens.space5;

  /// How far down the grid the card at [index] starts.
  double findTop(int index) => (index ~/ columns) * (cardHeight + rowGap);

  SliverGridDelegate get delegate => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: rowGap,
    crossAxisSpacing: columnGap,
    mainAxisExtent: cardHeight,
  );

  factory GridLayout.forWidth(
    double width, {
    required TextScaler textScaler,
    required double windowWidth,
    GridDisplay display = const GridDisplay(),
  }) {
    final narrowest = windowWidth < Tokens.narrowWindowWidth
        ? Tokens.gridCardNarrowMinWidth
        : Tokens.gridCardMinWidth;
    final columns =
        display.perRow ??
        max(1, ((width + columnGap) / (narrowest + columnGap)).floor());
    final cardWidth = (width - columnGap * (columns - 1)) / columns;
    final cardHeight = LibraryGridCard.heightFor(
      cardWidth,
      textScaler,
      display,
    );
    return GridLayout(
      columns: columns,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
    );
  }
}
