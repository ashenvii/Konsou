import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'caption_funnel.dart';

/// The Library list's columns, shared by its header bar and its rows so the
/// two always line up: the ones Display shows, at the row height it picked.
/// A row that would leave the name less than a grid card's width drops its
/// columns one at a time, in [dropOrder], until the name has that room; each
/// one dropped joins the small line under the name.
class ListColumns {
  const ListColumns([this.display = const ListDisplay()]);

  final ListDisplay display;

  bool shows(TitleProperty property) => display.shows(property);

  double get rowHeight => switch (display.rowHeight) {
    RowHeight.short => Tokens.listRowShort,
    RowHeight.medium => Tokens.listRowHeight,
    RowHeight.tall => Tokens.listRowTall,
  };

  /// The gap under each row, so neighbouring rows, their covers and a
  /// hovered row's wash stay apart (owner, 2026-12-01).
  static const rowGap = Tokens.space2;

  /// What each row takes down the list: its height, then [rowGap].
  double get rowExtent => rowHeight + rowGap;

  /// A row's cover: a little shorter than the row, two thirds as wide as tall.
  double get coverWidth =>
      ((rowHeight - Tokens.space3) * 2 / 3).roundToDouble();

  /// The checkbox's cell, the cover and the gap after it.
  double get lead => Tokens.touchTarget + coverWidth + Tokens.space3;

  /// The status chip open on the longest status word, "Not interested".
  static const status = Tokens.space5 * 6;

  /// The season cap's slot, then a count display of four places a side.
  // wide enough for "12 / 24 seasons" at the value size
  static const episodes = Tokens.space5 * 6;

  /// In front of the count, room for a franchise's season cap ("S2"), so the
  /// counts down the column keep one place whether a row has a cap or not.
  static const seasonSlot = Tokens.space5 + Tokens.space3;

  /// The places each number of the count takes, so the slashes line up.
  static const countDigits = 4;
  static const mal = Tokens.space5 * 2 + Tokens.space4;

  /// The longest type word, "TV Special".
  static const type = Tokens.space5 * 3 + Tokens.space2;

  /// Four digits, or "?".
  static const year = Tokens.space5 * 3;

  /// The menu key at the row's end and the gaps around it.
  static const trail = Tokens.space2 + Tokens.controlHeight + Tokens.space3;

  /// The order a row drops its columns in as it narrows.
  static const dropOrder = [
    TitleProperty.year,
    TitleProperty.type,
    TitleProperty.status,
    TitleProperty.malScore,
    TitleProperty.yourScore,
    TitleProperty.episodes,
  ];

  /// How wide [property]'s column is at this text size.
  static double widthOf(TitleProperty property, TextScaler textScaler) =>
      switch (property) {
        TitleProperty.status => status,
        TitleProperty.episodes => episodes,
        TitleProperty.malScore => mal,
        TitleProperty.yourScore => yourScore(textScaler),
        TitleProperty.type => type,
        TitleProperty.year => year,
      };

  /// What a row takes beside the name at this text size with [columns], every
  /// shown one by default. The status column counts on every tab, so all tabs
  /// drop their columns at one width.
  double besideName(TextScaler textScaler, {Set<TitleProperty>? columns}) {
    var width = lead + Tokens.space3 + trail;
    for (final property in columns ?? display.shown) {
      width += widthOf(property, textScaler);
    }
    return width;
  }

  /// The shown properties that have a column of their own in a row
  /// [rowWidth] wide: all of them while the name keeps a grid card's width,
  /// else what is left once [dropOrder] has taken enough.
  Set<TitleProperty> columnsFor(double rowWidth, TextScaler textScaler) {
    final kept = {...display.shown};
    for (final property in dropOrder) {
      if (rowWidth - besideName(textScaler, columns: kept) >=
          Tokens.gridCardMinWidth) {
        break;
      }
      kept.remove(property);
    }
    return kept;
  }

  static TextStyle captionStyle(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);

  static const yourScoreLabel = 'Your score';

  /// As wide as its caption and its funnel at the current text size, and
  /// never narrower than a two-digit well.
  static double yourScore(TextScaler textScaler) {
    final width = measureText(
      yourScoreLabel,
      captionStyle(Tokens.ink),
      textScaler: textScaler,
    ).width.ceilToDouble();
    return max(width + captionFunnelRoom + Tokens.space2, Tokens.space5 * 2);
  }
}
