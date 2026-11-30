import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'library_grid_card.dart';

/// How many cards fit across the Library's grid and how big each one is: as
/// many as fit at the narrowest card (Display's Card size, or the minimum
/// card width on Auto) with a gap between, sharing the width.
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

  SliverGridDelegate get delegate => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: rowGap,
    crossAxisSpacing: columnGap,
    mainAxisExtent: cardHeight,
  );

  factory GridLayout.forWidth(
    double width, {
    required TextScaler textScaler,
    GridDisplay display = const GridDisplay(),
  }) {
    final narrowest = display.cardWidth ?? Tokens.gridCardMinWidth;
    final columns = max(
      1,
      ((width + columnGap) / (narrowest + columnGap)).floor(),
    );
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
