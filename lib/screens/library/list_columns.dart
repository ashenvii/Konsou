import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
import '../../components/page_frame.dart';
import '../../components/row_titles.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'caption_funnel.dart';
import '../../components/touch_target.dart';

/// The Library list's columns, shared by its header bar and its rows so the
/// two always line up: the ones Display shows, at the row height it picked.
/// A row that would leave the name less than a grid card's width drops its
/// columns one at a time, in [dropOrder], until the name has that room; each
/// one dropped joins the small line under the name.
class ListColumns {
  const ListColumns([
    this.display = const ListDisplay(),
    this.phone = false,
    this.textScaler = TextScaler.noScaling,
  ]);

  /// The text size the rows are made tall enough for.
  final TextScaler textScaler;

  /// On a phone: the rows run to the window's edges, so the checkbox and the
  /// key at the end stand on the page's edges and are hit out to the
  /// window's.
  final bool phone;

  final ListDisplay display;

  bool shows(TitleProperty property) => display.shows(property);

  Set<TitleProperty> get _shown => {...listProperties.where(shows)};

  /// Display's row height, or more where larger text needs it.
  double get rowHeight => max(switch (display.rowHeight) {
    RowHeight.short => Tokens.listRowShort,
    RowHeight.medium => Tokens.listRowHeight,
    RowHeight.tall => Tokens.listRowTall,
  }, (RowTitles.heightFor(textScaler) + Tokens.space1).ceilToDouble());

  /// The room round the rows; a [phone]'s rows keep the sides themselves.
  EdgeInsets get pagePadding => phone
      ? EdgeInsets.only(bottom: PageFrame.content.bottom)
      : PageFrame.content;

  /// Where the checkbox stands in its cell: in the middle, or on a [phone]
  /// with its left on the page's edge.
  Alignment get checkAlignment => phone
      ? const Alignment(
          2 * PageFrame.edge / (Tokens.touchTarget - Tokens.checkboxSize) - 1,
          0,
        )
      : Alignment.center;

  /// The room after the key at the row's end. A [phone]'s key is hit past its
  /// own edge, which stands on the page's.
  double get endRoom =>
      phone ? PageFrame.edge - TouchTarget.overhang : Tokens.space3;

  double get _trail =>
      phone ? Tokens.space2 + Tokens.touchTarget + endRoom : trail;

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

  /// A bar worth reading, a season's cap and two counts of four digits.
  static const episodes = Tokens.space5 * 10;

  /// The score with its star, at least.
  static const mal = Tokens.space5 * 2 + Tokens.space4;

  /// Two digits, at least.
  static const yourScoreRoom = Tokens.space5 * 2;

  /// The menu key at the row's end and the gaps around it.
  static double get trail =>
      Tokens.space2 + TouchTarget.keyHeight + Tokens.space3;

  /// Where the menu key stands in a [row], from its top to its foot, so what
  /// it opens hangs under the row.
  Rect menuKeyOf(Rect row) {
    final right = row.right - (phone ? PageFrame.edge : Tokens.space3);
    return Rect.fromLTRB(
      right - TouchTarget.keyHeight,
      row.top,
      right,
      row.bottom,
    );
  }

  /// The most room the name takes. What a wide row has over goes between the
  /// columns, so the eye never crosses an empty half window to a number.
  static const nameWidest = Tokens.space5 * 20;

  /// The order a row drops its columns in as it narrows.
  static const dropOrder = [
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

  /// How much wider the rooms made for ordinary numbers are at this text size.
  static double growFor(TextScaler textScaler) =>
      max(1, textScaler.scale(Tokens.text2) / Tokens.text2);

  static double _measure(TitleProperty property, TextScaler textScaler) =>
      switch (property) {
        TitleProperty.episodes => _captioned(
          property,
          episodes * growFor(textScaler),
          textScaler,
        ),
        TitleProperty.malScore => _captioned(
          property,
          mal * growFor(textScaler),
          textScaler,
        ),
        TitleProperty.yourScore => _captioned(
          property,
          yourScoreRoom * growFor(textScaler),
          textScaler,
        ),
        // under the name, never a column
        TitleProperty.status || TitleProperty.type || TitleProperty.year => 0,
      };

  /// What a row takes beside the name at this text size with [columns], every
  /// shown one by default: each column with the [gap] before it.
  double besideName(TextScaler textScaler, {Set<TitleProperty>? columns}) {
    final shown = columns ?? _shown;
    var width = lead + _trail;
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
    final kept = _shown;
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
