import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'library_grid_card.dart';
import 'library_top.dart';

/// How many cards go across the Library's grid and how big each one is, with a
/// gap between, sharing the width. On Auto as many as fit at the narrowest
/// card (narrower in a window under [Tokens.narrowWindowWidth], so two fit
/// across a small phone; wider in the Wide view). Else Display's Across count
/// at any width, as far as a phone's cards stay wide enough to tell apart. A
/// phone on its side has little room down, so Auto there adds cards until a
/// whole one fits under the page's top.
class GridLayout {
  const GridLayout({
    required this.columns,
    required this.cardWidth,
    required this.cardHeight,
  });

  final int columns;
  final double cardWidth;
  final double cardHeight;

  static const columnGap = Tokens.space3;

  /// Between two rows of cards: twice the gap across, so each row reads as one
  /// line (owner, 2026-12-24).
  static const rowGap = columnGap * 2;

  /// How far down the grid the card at [index] starts.
  double findTop(int index) => (index ~/ columns) * (cardHeight + rowGap);

  SliverGridDelegate get delegate => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: rowGap,
    crossAxisSpacing: columnGap,
    mainAxisExtent: cardHeight,
  );

  /// For the page [context] is in, [pageWidth] wide, less [beside] at its
  /// right.
  factory GridLayout.of(
    BuildContext context, {
    required double pageWidth,
    required GridDisplay display,
    double beside = 0,
  }) {
    final window = MediaQuery.sizeOf(context);
    return GridLayout.forWidth(
      pageWidth - PageFrame.content.horizontal - beside,
      textScaler: MediaQuery.textScalerOf(context),
      windowWidth: window.width,
      display: display,
      phone: isPhone(context),
      roomDown: isPhoneOnSide(context)
          ? window.height - LibraryTop.headingHeight
          : null,
    );
  }

  /// The most cards that go across [width] with [display]: on a [phone] only
  /// as many as stay wide enough to tell apart.
  static int mostFor(
    double width,
    GridDisplay display, {
    required bool phone,
  }) => phone
      ? _fits(
          width,
          display.wide ? Tokens.wideCardNarrowMinWidth : Tokens.cardFewestWidth,
        ).clamp(display.fewestPerRow + 1, display.mostPerRow)
      : display.mostPerRow;

  static int _fits(double width, double card) =>
      max(1, ((width + columnGap) / (card + columnGap)).floor());

  /// [roomDown] is a [phone]'s room under the page's top while it is held on
  /// its side; null otherwise.
  factory GridLayout.forWidth(
    double width, {
    bool phone = false,
    double? roomDown,
    required TextScaler textScaler,
    required double windowWidth,
    GridDisplay display = const GridDisplay(),
  }) {
    final narrowest = display.wide
        ? (roomDown == null
              ? Tokens.wideCardMinWidth
              : Tokens.wideCardNarrowMinWidth)
        : windowWidth < Tokens.narrowWindowWidth
        ? Tokens.gridCardNarrowMinWidth
        : Tokens.gridCardMinWidth;
    double widthOf(int columns) =>
        (width - columnGap * (columns - 1)) / columns;
    double heightOf(int columns) =>
        LibraryGridCard.heightFor(widthOf(columns), textScaler, display);
    var columns = switch (display.perRow) {
      final count? => min(count, mostFor(width, display, phone: phone)),
      // Name's letter strip would leave a small phone one huge card
      null => max(phone && !display.wide ? 2 : 1, _fits(width, narrowest)),
    };
    if (roomDown != null && display.auto && !display.wide) {
      while (heightOf(columns) > roomDown &&
          widthOf(columns + 1) >= Tokens.cardCoverOnlyWidth) {
        columns++;
      }
    }
    final cardWidth = widthOf(columns);
    final cardHeight = heightOf(columns);
    return GridLayout(
      columns: columns,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
    );
  }
}
