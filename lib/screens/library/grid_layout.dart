import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'library_grid_card.dart';

/// How many cards go across the Library's grid and how big each one is, with a
/// gap between, sharing the width. On Auto as many as fit at the narrowest
/// card (narrower in a window under [Tokens.narrowWindowWidth], so two fit
/// across a small phone; wider in the Wide view). Else Display's Across count
/// at any width.
class GridLayout {
  const GridLayout({
    required this.columns,
    required this.cardWidth,
    required this.cardHeight,
    required this.rowGap,
  });

  final int columns;
  final double cardWidth;
  final double cardHeight;

  /// Between two rows of cards: a little more than across, so a row of covers
  /// reads as one line. Wide cards stand the same apart both ways.
  final double rowGap;

  static const columnGap = Tokens.space3;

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
    final narrowest = display.wide
        ? Tokens.wideCardMinWidth
        : windowWidth < Tokens.narrowWindowWidth
        ? Tokens.gridCardNarrowMinWidth
        : Tokens.gridCardMinWidth;
    int fits(double card) =>
        max(1, ((width + columnGap) / (card + columnGap)).floor());
    final columns = display.perRow ?? fits(narrowest);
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
      rowGap: display.wide ? columnGap : Tokens.space4,
    );
  }
}
