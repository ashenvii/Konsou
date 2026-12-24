import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
import '../../components/status_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/row_labels.dart';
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

  /// The room between two columns, and between the name and the first. A
  /// sorted caption's arrow and its funnel hang off its right; the funnel's
  /// room the column keeps beside its caption and this gap hold both.
  static const gap = Tokens.space4;

  /// The status chip open on the longest status word, "Rewatching", at
  /// least. The chip rests at the column's end and opens leftward into the
  /// room.
  static const status = Tokens.space5 * 6;

  /// A season's cap, a bar and a count of two places a side, at least.
  static const episodes = Tokens.space5 * 6;

  /// The score with its star, at least.
  static const mal = Tokens.space5 * 2 + Tokens.space4;

  /// A two-digit well, at least.
  static const yourScoreWell = Tokens.space5 * 2;

  /// The longest type word, "TV Special", at least.
  static const type = Tokens.space5 * 3 + Tokens.space2;

  /// Four digits, or "?", at least.
  static const year = Tokens.space5 * 3;

  /// The menu key at the row's end and the gaps around it.
  static const trail = Tokens.space2 + Tokens.controlHeight + Tokens.space3;

  /// The most room the name takes. What a wide row has over goes between the
  /// columns, so the eye never crosses an empty half window to a number.
  static const nameWidest = Tokens.space5 * 20;

  /// The order a row drops its columns in as it narrows.
  static const dropOrder = [
    TitleProperty.year,
    TitleProperty.type,
    TitleProperty.status,
    TitleProperty.malScore,
    TitleProperty.yourScore,
    TitleProperty.episodes,
  ];

  /// How wide [property]'s caption is at this text size.
  static double captionWidth(TitleProperty property, TextScaler textScaler) =>
      measureText(
        formatProperty(property),
        captionStyle(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble();

  // what a caption needs to sit centred with a funnel's room either side
  static double _captioned(
    TitleProperty property,
    double content,
    TextScaler textScaler,
  ) => max(content, captionWidth(property, textScaler) + captionFunnelRoom * 2);

  // widths measured per text size, kept until the fonts change; every row
  // asks for them on each build
  static final _widths = <(TitleProperty, TextScaler), double>{};
  static var _watchingFonts = false;

  /// How wide [property]'s column is at this text size: its values, or its
  /// caption centred with a funnel's room either side, whichever is wider.
  static double widthOf(TitleProperty property, TextScaler textScaler) {
    if (!_watchingFonts) {
      PaintingBinding.instance.systemFonts.addListener(_widths.clear);
      _watchingFonts = true;
    }
    return _widths[(property, textScaler)] ??= _measure(property, textScaler);
  }

  static double _measure(TitleProperty property, TextScaler textScaler) =>
      switch (property) {
        TitleProperty.status => max(status, StatusChip.widest(textScaler)),
        TitleProperty.episodes => _captioned(property, episodes, textScaler),
        TitleProperty.malScore => _captioned(property, mal, textScaler),
        TitleProperty.yourScore => _captioned(
          property,
          yourScoreWell,
          textScaler,
        ),
        TitleProperty.type => _captioned(
          property,
          max(
            type,
            measureText(
              formatType('tv_special'),
              AppText.label(Tokens.ink),
              textScaler: textScaler,
            ).width.ceilToDouble(),
          ),
          textScaler,
        ),
        TitleProperty.year => _captioned(property, year, textScaler),
      };

  /// Where the middle of [property]'s values sits from its column's start,
  /// which its caption is centred on: the status chip at rest at the end
  /// (pulled in only as far as large text needs to keep its caption clear of
  /// the next column), else the column's
  /// middle.
  static double centreOf(TitleProperty property, TextScaler textScaler) {
    final width = widthOf(property, textScaler);
    return switch (property) {
      TitleProperty.status =>
        width -
            max(
              Tokens.statusChipHeight / 2,
              captionWidth(property, textScaler) / 2 - gap,
            ),
      _ => width / 2,
    };
  }

  /// What a row takes beside the name at this text size with [columns], every
  /// shown one by default: each column with the [gap] before it. The status
  /// column counts on every tab, so all tabs drop their columns at one width.
  double besideName(TextScaler textScaler, {Set<TitleProperty>? columns}) {
    final shown = columns ?? display.shown;
    var width = lead + trail;
    if (shown.isEmpty) return width + Tokens.space3;
    for (final property in shown) {
      width += gap + widthOf(property, textScaler);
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

  /// What a row [rowWidth] wide has over with [columns] drawn and the name at
  /// its widest, shared out: this much before each column and after the last.
  double spareFor(
    double rowWidth,
    TextScaler textScaler,
    Set<TitleProperty> columns,
  ) {
    if (columns.isEmpty) return 0;
    final over =
        rowWidth - besideName(textScaler, columns: columns) - nameWidest;
    return max(0, over / (columns.length + 1)).floorToDouble();
  }

  /// A row's [cells] after the name, each in its column's width with the
  /// [gap] and the row's [spare] before it and the spare once more after the
  /// last, or the small gap a row with none keeps before its end.
  static List<Widget> spaced(
    List<(TitleProperty, Widget)> cells,
    TextScaler textScaler, {
    double spare = 0,
  }) => cells.isEmpty
      ? const [SizedBox(width: Tokens.space3)]
      : [
          for (final (property, cell) in cells) ...[
            SizedBox(width: gap + spare),
            SizedBox(width: widthOf(property, textScaler), child: cell),
          ],
          SizedBox(width: spare),
        ];

  static TextStyle captionStyle(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);
}
