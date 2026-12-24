import 'dart:math';

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../components/app_checkbox.dart';
import '../../components/cap_centered.dart';
import '../../components/card_name.dart';
import '../../components/close_only_guard.dart';
import '../../components/cover_hero.dart';
import '../../components/cover_image.dart';
import '../../components/edged_plate.dart';
import '../../components/hairline.dart';
import '../../components/hover_mark.dart';
import '../../components/icon_square_button.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/progress_bar.dart';
import '../../components/skeleton_swap.dart';
import '../../components/spring_to.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/score_star.dart';
import '../../library/entry_status.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'row_tap_area.dart';
import 'title_progress.dart';

/// A Library title as a card: one plate with the cover, and nothing on or
/// touching the picture. Under the cover, or beside it when [display] is
/// Wide, stand the name on two lines, a small line of facts, the checkbox
/// with the status beside it, and how far you are. Display says which of them
/// show, and what is left moves up beside the checkbox ([CheckLine]), so no
/// line stands empty and the card gets shorter. A plus for one more episode takes your score's place under the
/// pointer, and always on touch. The pointer and keyboard focus lighten the
/// plate, a press shrinks it. Right click (a long press on touch) opens the
/// title's quick panel.
class LibraryGridCard extends StatelessWidget {
  const LibraryGridCard({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onCheck,
    required this.onPlus,
    this.showStatus = false,
    required this.onContextMenu,
    this.held = false,
    this.display = const GridDisplay(),
  });

  /// What the card shows besides its cover and name, and which way it lies.
  final GridDisplay display;

  /// Lit as if hovered, as the card whose quick panel is open.
  final bool held;

  final LibraryRow row;

  /// Says the status beside the checkbox though [display] leaves it out: a
  /// title whose status just changed, on a tab of another one.
  final bool showStatus;

  final VoidCallback onOpen;

  /// The checkbox was ticked or cleared.
  final ValueChanged<bool> onCheck;

  /// One more episode, for a title being watched.
  final VoidCallback onPlus;

  final ValueChanged<Offset> onContextMenu;

  // a Wide card with Auto's room has the larger name and more air
  static bool _isRoomy(double width, GridDisplay display) =>
      display.wide && width >= Tokens.wideCardMinWidth;

  /// The room round the words of a card [width] wide.
  static EdgeInsets paddingFor(double width, GridDisplay display) =>
      _padFor(roomy: _isRoomy(width, display));

  // the longest status word and a score of 10 fit side by side on Auto's
  // narrowest card
  static EdgeInsets _padFor({required bool roomy}) =>
      EdgeInsets.all(roomy ? Tokens.space3 : Tokens.space2);

  static final _statusStyle = AppText.label(Tokens.ink);

  // a line of small facts or of numbers, as tall as its text needs
  static double _lineHeight(TextScaler textScaler) =>
      textScaler.scale(Tokens.cardLineHeight);

  static double _statusHeight(TextScaler textScaler) =>
      max(Tokens.cardFootHeight, _lineHeight(textScaler));

  /// The height a card of [width] takes, with the lines [display] shows. A
  /// Wide card is as tall as its words, and its cover follows.
  static double heightFor(
    double width,
    TextScaler textScaler, [
    GridDisplay display = const GridDisplay(),
  ]) {
    final roomy = _isRoomy(width, display);
    final line = _lineHeight(textScaler);
    final words =
        _padFor(roomy: roomy).vertical +
        CardName.heightFor(textScaler, large: roomy) +
        (display.showsFacts ? line : 0) +
        (display.checkLine == CheckLine.name
            ? 0
            : _gapFor(display) + _statusHeight(textScaler)) +
        (display.showsProgress ? line : 0) +
        (_hasBarBelow(display) ? _barHeight : 0);
    return display.wide ? words : CoverImage.heightFor(width) + 1 + words;
  }

  // between the name's part and the checkbox's line, at least: a short name
  // leaves its second line there too
  static double _gapFor(GridDisplay display) => !display.wide
      ? Tokens.space1
      : display.showsFacts
      ? Tokens.space3
      : Tokens.space2;

  // beside the checkbox a narrow card has room for the numbers alone, so the
  // bar goes under them, the card's whole width
  static bool _hasBarBelow(GridDisplay display) =>
      !display.wide && display.checkLine == CheckLine.progress;

  // the checkbox and the gap after it
  static const double _checkRoom = Tokens.checkboxSize + Tokens.besideGap;

  static const double _barHeight = Tokens.space1 + Tokens.progressHeight;

  /// The room a Wide card of [card]'s size gives its cover: the whole cover at
  /// the card's height, cut at the sides on a card too narrow for it.
  static Size wideCoverSize(Size card) => Size(
    max(
      0,
      min(
        card.height / CoverImage.heightFor(1),
        min(card.width / 3, card.width - Tokens.touchTarget),
      ),
    ),
    card.height,
  );

  Widget _facts(TextScaler textScaler) {
    final linked = !row.isNotLinked && !row.isLoadingDetails;
    final type = row.mediaType;
    final words = joinParts([
      if (display.shows(TitleProperty.type) && type != null && type.isNotEmpty)
        formatType(type),
      if (display.shows(TitleProperty.year) && linked)
        formatCardWhen(row.startDate, notAired: row.isNotAired),
    ]);
    return SizedBox(
      height: _lineHeight(textScaler),
      child: Row(
        spacing: Tokens.space2,
        children: [
          if (words.isNotEmpty)
            // the score fits in its share; the words end in dots before it does
            Flexible(
              flex: 3,
              child: OneLineText(
                words,
                style: AppText.caption(Tokens.inkMuted),
              ),
            ),
          // nothing while MAL is asked, then the score fades in
          if (display.shows(TitleProperty.malScore) && linked)
            Flexible(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SkeletonSwap(
                  loading: row.isScorePending,
                  skeleton: const SizedBox.shrink(),
                  child: MalScoreLine(score: row.malScore),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // the word gives way to a card too narrow for it
  Widget _statusWord() => CapCentered(
    style: _statusStyle,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(row.status.label, maxLines: 1, style: _statusStyle),
    ),
  );

  Widget _checkLine(
    TextScaler textScaler, {
    required bool pointed,
    required Widget beside,
    required double height,
  }) {
    final completed = row.status == EntryStatus.completed;
    final score = display.shows(TitleProperty.yourScore) ? row.score : null;
    final plus = row.status.isWatching && (pointed || TouchTarget.active);
    // the checkbox and what stands at the end keep to the first line of a
    // name that takes two
    Widget onFirstLine(Widget child) => SizedBox(
      height: height,
      child: Center(widthFactor: 1, child: child),
    );
    final named = display.checkLine == CheckLine.name;
    return SizedBox(
      height: named ? null : height,
      child: LayoutBuilder(
        builder: (context, room) => Row(
          crossAxisAlignment: named
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            // the keys go from card to card; 3 and plus do these two's work
            onFirstLine(
              ExcludeFocus(
                child: CloseOnlyGuard(
                  child: AppCheckbox(
                    value: completed ? CheckValue.checked : CheckValue.empty,
                    onChanged: (value) => onCheck(value == CheckValue.checked),
                    completes: true,
                    // the gap beside the box takes the tap too
                    zone: Size(min(_checkRoom, room.maxWidth), height),
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
            ),
            // the gaps are the words', so they go with them on a card too
            // narrow
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: display.wide ? Tokens.space3 : Tokens.space1,
                ),
                child: beside,
              ),
            ),
            // the plus and your score share one place, so neither moves
            // anything as it comes. The plus is taller than a name's line, so
            // it goes past it both ways and the two stay level
            onFirstLine(
              OverflowBox(
                fit: OverflowBoxFit.deferToChild,
                maxHeight: max(height, Tokens.cardFootHeight),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: max(0, room.maxWidth - _checkRoom),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        if (score != null)
                          Visibility.maintain(
                            visible: !plus,
                            child: _YourScore(
                              score,
                              // a phone's two across have no room for it
                              star:
                                  room.maxWidth >=
                                  Tokens.gridCardMinWidth - 2 * Tokens.space2,
                            ),
                          ),
                        if (row.status.isWatching)
                          Visibility(
                            visible: plus,
                            maintainSize: true,
                            maintainAnimation: true,
                            maintainState: true,
                            child: ExcludeFocus(
                              child: CloseOnlyGuard(
                                child: SizedBox.square(
                                  dimension: Tokens.cardFootHeight,
                                  child: IconSquareButton(
                                    icon: AppIcons.plus,
                                    label: 'One episode more',
                                    onPressed: onPlus,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _words(
    TextScaler textScaler, {
    required bool pointed,
    required bool roomy,
  }) {
    final name = CardName(
      row.name,
      loading: row.isLoadingDetails,
      held: display.checkLine == CheckLine.name,
      large: roomy,
    );
    final line = display.checkLine;
    // the checkbox never stands alone: with no number to give, the status
    final silent =
        line == CheckLine.progress &&
        !isUnderway(row) &&
        formatLength(row).isEmpty &&
        row.seasonNumber == null;
    final beside = silent || (showStatus && line != CheckLine.name)
        ? _statusWord()
        : switch (line) {
            CheckLine.status => _statusWord(),
            CheckLine.progress => TitleProgress(
              row,
              bar: !_hasBarBelow(display),
            ),
            CheckLine.name => name,
          };
    final check = _checkLine(
      textScaler,
      pointed: pointed,
      beside: beside,
      height: line == CheckLine.name
          ? CardName.heightFor(textScaler, large: roomy) / 2
          : _statusHeight(textScaler),
    );
    final share = getWatchedShare(row);
    return Padding(
      padding: _padFor(roomy: roomy),
      child: line == CheckLine.name
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [check, if (display.showsFacts) _facts(textScaler)],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // a short name keeps its facts right under it, and the line
                // it leaves stands over the checkbox
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, if (display.showsFacts) _facts(textScaler)],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    check,
                    if (display.showsProgress)
                      SizedBox(
                        height: _lineHeight(textScaler),
                        child: TitleProgress(row),
                      ),
                    if (_hasBarBelow(display))
                      SizedBox(
                        height: _barHeight,
                        child: Padding(
                          padding: const EdgeInsets.only(top: Tokens.space1),
                          child: isUnderway(row) && share != null
                              ? ProgressBar(
                                  share,
                                  quiet: !row.status.isWatching,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _cover(double width) => CoverHero(
    entryId: row.entryId,
    child: CoverView(
      malId: row.malId,
      width: width,
      loading: row.isLoadingDetails,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    return RowTapArea(
      onOpen: onOpen,
      onContextMenu: onContextMenu,
      builder: (context, state) {
        final lit = held || state.hovered || state.focused;
        Widget wordsFor(double width) => _words(
          textScaler,
          pointed: state.hovered || state.focused,
          roomy: _isRoomy(width, display),
        );
        // a spring: a press let go halfway turns back from where the card is
        return SpringTo(
          value: state.pressed ? Tokens.cardPressScale : 1,
          response: Tokens.springPressResponse,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: HoverMark(
            on: lit,
            corners: Tokens.wellCorners,
            child: EdgedPlate(
              fill: Tokens.surface,
              child: LayoutBuilder(
                builder: (context, room) {
                  final words = wordsFor(room.maxWidth);
                  return display.wide
                      ? _wide(room.biggest, words)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _cover(room.maxWidth),
                            const Hairline.inPanel(),
                            SizedBox(
                              height:
                                  heightFor(
                                    room.maxWidth,
                                    textScaler,
                                    display,
                                  ) -
                                  CoverImage.heightFor(room.maxWidth) -
                                  1,
                              child: words,
                            ),
                          ],
                        );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _wide(Size card, Widget words) {
    final cover = wideCoverSize(card);
    final whole = card.height / CoverImage.heightFor(1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: cover.width,
          child: ClipRect(
            child: OverflowBox(
              minWidth: whole,
              maxWidth: whole,
              child: _cover(whole),
            ),
          ),
        ),
        Expanded(child: words),
      ],
    );
  }
}

/// Your score on a card: a garnet star and the number, or the number alone in
/// garnet.
class _YourScore extends StatelessWidget {
  const _YourScore(this.score, {required this.star});

  final int score;
  final bool star;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your score $score',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (star) ...const [
          ScoreStar(size: Tokens.text1, color: Tokens.pop),
          SizedBox(width: Tokens.space1),
        ],
        Text(
          '$score',
          maxLines: 1,
          style: AppText.tally(star ? Tokens.inkSoft : Tokens.pop),
        ),
      ],
    ),
  );
}
