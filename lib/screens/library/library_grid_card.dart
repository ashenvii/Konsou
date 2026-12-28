import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/shown_name.dart';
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
import '../../components/score_tip.dart';
import '../../components/season_tag.dart';
import '../../components/skeleton_swap.dart';
import '../../components/spring_to.dart';
import '../../components/tap_reach.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/score_star.dart';
import '../../library/entry_status.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'episode_bar.dart';
import 'episode_count.dart';
import 'row_tap_area.dart';

/// A Library title as a card: one plate with the cover, and nothing on or
/// touching the picture. Every detail has a place of its own that holds
/// whatever the title's status and whatever else [display] turns off.
///
/// Under the cover stand the episode bar, the name on two lines, the type and
/// year with MAL's score at the end, the episodes with their count at the end,
/// and last the checkbox with the status beside it and your score. A detail
/// turned off takes its line with it, so the grid's cards get shorter alike.
///
/// A Wide card has the cover at its left and one height whatever shows. With
/// the room for it the three numbers stand in a column at the right, each
/// under its name; a narrower one has a card's lines.
///
/// A card too narrow for the status word goes without it, and one under
/// [Tokens.cardCoverOnlyWidth] is its cover and bar alone.
///
/// A plus for one more episode comes under the pointer on what you watch, and
/// stays on touch; on a card's lines it takes your score's place. The pointer
/// and keyboard focus lighten the plate, a press shrinks it. Right click (a
/// long press on touch) opens the title's quick panel.
class LibraryGridCard extends StatelessWidget {
  const LibraryGridCard({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onCheck,
    required this.onPlus,
    required this.onContextMenu,
    this.held = false,
    this.display = const GridDisplay(),
  });

  /// What the card shows besides its cover and name, and which way it lies.
  final GridDisplay display;

  /// Lit as if hovered, as the card whose quick panel is open.
  final bool held;

  final LibraryRow row;

  final VoidCallback onOpen;

  /// The checkbox was ticked or cleared.
  final ValueChanged<bool> onCheck;

  /// One more episode, for a title being watched.
  final VoidCallback onPlus;

  final ValueChanged<Offset> onContextMenu;

  // a Wide card with Auto's room has the larger name and more air
  static bool _isRoomy(double width, GridDisplay display) =>
      display.wide && width >= Tokens.wideCardMinWidth;

  // the larger name needs more, or a long word breaks in two
  static bool _hasLargeName(double width, GridDisplay display) =>
      display.wide && width >= Tokens.wideCardMinWidth + Tokens.space5 * 4;

  /// Whether a card [width] wide is its cover and bar alone.
  static bool isCoverOnly(double width, GridDisplay display) =>
      !display.wide && width < Tokens.cardCoverOnlyWidth;

  /// The room round the words of a card [width] wide.
  static EdgeInsets paddingFor(double width, GridDisplay display) =>
      _padFor(roomy: _isRoomy(width, display));

  // the longest status word and a score of 10 fit side by side on Auto's
  // narrowest card
  static EdgeInsets _padFor({required bool roomy}) =>
      EdgeInsets.all(roomy ? Tokens.space3 : Tokens.space2);

  static TextStyle get _statusStyle => AppText.label(Tokens.ink);

  // a line of small facts or of numbers, as tall as its text needs
  static double _lineHeight(TextScaler textScaler) =>
      textScaler.scale(Tokens.cardLineHeight);

  static double _statusHeight(TextScaler textScaler) =>
      max(Tokens.cardFootHeight, _lineHeight(textScaler));

  /// The height a card of [width] takes, with the lines [display] shows. A
  /// Wide card keeps the height of all of them, so its cover never changes
  /// size.
  static double heightFor(
    double width,
    TextScaler textScaler, [
    GridDisplay display = const GridDisplay(),
  ]) {
    if (isCoverOnly(width, display)) {
      return CoverImage.heightFor(width) +
          1 +
          (display.shows(TitleProperty.episodes)
              ? Tokens.space2 * 2 + Tokens.progressHeight
              : 0);
    }
    final roomy = _isRoomy(width, display);
    final line = _lineHeight(textScaler);
    final padding = _padFor(roomy: roomy).vertical;
    final fixed =
        padding +
        CardName.heightFor(textScaler, large: _hasLargeName(width, display)) +
        Tokens.space1 +
        _statusHeight(textScaler);
    if (display.wide) {
      final words = fixed + Tokens.space1 + line * (roomy ? 1 : 2) + _barHeight;
      return roomy
          ? max(words + Tokens.space2, padding + _numberHeight(textScaler) * 3)
          : words;
    }
    return CoverImage.heightFor(width) +
        1 +
        fixed +
        (display.shows(TitleProperty.episodes) ? _barHeight + line : 0) +
        (display.showsFacts ? line : 0) +
        (_hasLines(display) ? Tokens.space1 : 0);
  }

  // whether lines of facts stand between the name and the checkbox
  static bool _hasLines(GridDisplay display) =>
      display.showsFacts || display.shows(TitleProperty.episodes);

  // the bar and the gap between it and the words
  static const double _barHeight = Tokens.space2 + Tokens.progressHeight;

  // the least room a line needs for a word beside its number; Auto's
  // narrowest cards, in either view, have it
  static const double _wordRoom = Tokens.space5 * 5;

  // the checkbox and the gap after it
  static const double _checkRoom = Tokens.checkboxSize + Tokens.besideGap;

  // a Wide card's number under its name, and the column of them
  static double _numberHeight(TextScaler textScaler) =>
      _lineHeight(textScaler) * 2 + Tokens.space1;
  static const double _numbersWidth = Tokens.space5 * 3 + Tokens.space4;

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

  bool get _isLinked => !row.isNotLinked && !row.isLoadingDetails;

  // the type and the year, as far as they show
  String get _facts => joinParts([
    if (row.mediaType case final type?
        when display.shows(TitleProperty.type) && type.isNotEmpty)
      formatType(type),
    if (display.shows(TitleProperty.year) && _isLinked)
      formatCardWhen(row.startDate, notAired: row.isNotAired),
  ]);

  // nothing while MAL is asked, then the score fades in
  Widget get _malScore => SkeletonSwap(
    loading: row.isScorePending,
    skeleton: const SizedBox.shrink(),
    child: MalScoreLine(score: row.malScore, size: Tokens.text2),
  );

  Widget _factsLine(TextScaler textScaler) {
    final scored = display.shows(TitleProperty.malScore);
    final facts = _facts;
    return _ValueLine(
      height: _lineHeight(textScaler),
      words: facts.isEmpty && scored && _isLinked
          ? formatProperty(TitleProperty.malScore)
          : facts,
      value: scored && _isLinked ? _malScore : null,
    );
  }

  // what stands beside the count: how many are waiting, else its name
  String get _episodesWords =>
      formatBehind(row) ?? formatProperty(TitleProperty.episodes);

  Widget _episodesLine(TextScaler textScaler) => _ValueLine(
    height: _lineHeight(textScaler),
    words: _episodesWords,
    fresh: formatBehind(row) != null,
    wordRoom: _wordRoom,
    season: row.seasonNumber,
    value: EpisodeCount(row),
  );

  // the status, or with the status off what the checkbox beside it is for.
  // The word gives way to a card too narrow for it
  Widget _statusWord() {
    final completed = row.status == EntryStatus.completed;
    final (word, style) = display.shows(TitleProperty.status)
        ? (row.status.label, _statusStyle)
        : (
            completed ? EntryStatus.completed.label : 'Mark completed',
            AppText.caption(completed ? Tokens.ink : Tokens.inkMuted),
          );
    return CapCentered(
      style: style,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(word, maxLines: 1, style: style),
      ),
    );
  }

  Widget _foot(
    TextScaler textScaler, {
    required bool pointed,
    required bool withScore,
  }) {
    final completed = row.status == EntryStatus.completed;
    final score = withScore && display.shows(TitleProperty.yourScore)
        ? row.score
        : null;
    final plus = row.status.isWatching && (pointed || TouchTarget.active);
    final height = _statusHeight(textScaler);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, room) => Row(
          children: [
            // the keys go from card to card; 3 and plus do these two's work
            ExcludeFocus(
              child: CloseOnlyGuard(
                // its own room, not a touch key's: TapReach widens the tap
                child: SizedBox(
                  width: min(_checkRoom, room.maxWidth),
                  height: height,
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
            // the gap is the word's, so it goes with it on a card too narrow
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: Tokens.space1),
                child: !display.wide && room.maxWidth < _wordRoom
                    ? null
                    : ExcludeSemantics(child: _statusWord()),
              ),
            ),
            // the plus and your score share one place, so neither moves
            // anything as it comes
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: max(0, room.maxWidth - _checkRoom),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    if (score != null)
                      ExcludeSemantics(
                        child: Visibility.maintain(
                          visible: !plus,
                          child: _YourScore(
                            score,
                            // a phone's two across have no room for it
                            star:
                                room.maxWidth >=
                                Tokens.gridCardMinWidth - 2 * Tokens.space2,
                          ),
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
          ],
        ),
      ),
    );
  }

  Widget _name({bool large = false}) => ShownName(
    malId: row.malId,
    name: row.name,
    builder: (name) => ExcludeSemantics(
      child: CardName(name, loading: row.isLoadingDetails, large: large),
    ),
  );

  // under a card's cover, or beside it on a Wide card with no room for the
  // column of numbers
  Widget _lines(TextScaler textScaler, {required bool pointed}) {
    final bar = display.shows(TitleProperty.episodes) ? EpisodeBar(row) : null;
    const pad = Tokens.space2;
    return TapReach(
      fromFoot:
          pad + (display.wide ? _barHeight : 0) + _statusHeight(textScaler) / 2,
      start: pad + Tokens.checkboxSize / 2,
      end: row.status.isWatching ? pad + Tokens.cardFootHeight / 2 : null,
      child: Padding(
        padding: _padFor(roomy: false),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (bar != null && !display.wide) ...[
              bar,
              const SizedBox(height: Tokens.space2),
            ],
            _name(),
            if (display.wide)
              const Spacer()
            else if (_hasLines(display))
              const SizedBox(height: Tokens.space1),
            if (display.showsFacts)
              ExcludeSemantics(child: _factsLine(textScaler)),
            if (display.shows(TitleProperty.episodes))
              ExcludeSemantics(child: _episodesLine(textScaler)),
            const SizedBox(height: Tokens.space1),
            _foot(textScaler, pointed: pointed, withScore: true),
            if (display.wide) ...[
              const SizedBox(height: Tokens.space2),
              SizedBox(height: Tokens.progressHeight, child: bar),
            ],
          ],
        ),
      ),
    );
  }

  // the bar alone, the name and the status only said
  Widget _coverFoot() => display.shows(TitleProperty.episodes)
      ? Padding(
          padding: const EdgeInsets.all(Tokens.space2),
          child: EpisodeBar(row),
        )
      : const SizedBox.expand();

  // each number keeps its third of the height, so the one above or below it
  // turned off moves nothing
  Widget _numbers() {
    final score = row.score;
    final none = Text('-', style: AppText.tally(Tokens.inkMuted));
    final cells = [
      (TitleProperty.malScore, _isLinked ? _malScore : none),
      (
        TitleProperty.yourScore,
        score == null ? none : _YourScore(score, star: true),
      ),
      (TitleProperty.episodes, EpisodeCount(row)),
    ];
    return SizedBox(
      width: _numbersWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (property, number) in cells)
            Expanded(
              child: display.shows(property)
                  ? _NamedNumber(
                      name: property == TitleProperty.episodes
                          ? _episodesWords
                          : formatProperty(property),
                      fresh:
                          property == TitleProperty.episodes &&
                          formatBehind(row) != null,
                      season: property == TitleProperty.episodes
                          ? row.seasonNumber
                          : null,
                      number: number,
                    )
                  : const SizedBox.expand(),
            ),
        ],
      ),
    );
  }

  Widget _roomyWords(
    TextScaler textScaler, {
    required bool pointed,
    required bool large,
  }) => Padding(
    padding: _padFor(roomy: true),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: TapReach(
            fromFoot: _barHeight + _statusHeight(textScaler) / 2,
            start: Tokens.checkboxSize / 2,
            end: row.status.isWatching ? Tokens.cardFootHeight / 2 : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _name(large: large),
                SizedBox(
                  height: _lineHeight(textScaler),
                  child: ExcludeSemantics(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: OneLineText(
                        _facts,
                        style: AppText.caption(Tokens.inkMuted),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                _foot(textScaler, pointed: pointed, withScore: false),
                const SizedBox(height: Tokens.space2),
                SizedBox(
                  height: Tokens.progressHeight,
                  child: display.shows(TitleProperty.episodes)
                      ? EpisodeBar(row)
                      : null,
                ),
              ],
            ),
          ),
        ),
        if (display.shows(TitleProperty.malScore) ||
            display.shows(TitleProperty.yourScore) ||
            display.shows(TitleProperty.episodes)) ...[
          const SizedBox(width: Tokens.space3),
          ExcludeSemantics(child: _numbers()),
        ],
      ],
    ),
  );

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
      row: row,
      onOpen: onOpen,
      onContextMenu: onContextMenu,
      builder: (context, state) {
        final lit = held || state.hovered || state.focused;
        final pointed = state.hovered || state.focused;
        Widget wordsFor(double width) => isCoverOnly(width, display)
            ? _coverFoot()
            : _isRoomy(width, display)
            ? _roomyWords(
                textScaler,
                pointed: pointed,
                large: _hasLargeName(width, display),
              )
            : _lines(textScaler, pointed: pointed);
        // a spring: a press let go halfway turns back from where the card is.
        // Under a finger its words would wobble, so it is only washed
        return SpringTo(
          value: state.pressed && !TouchTarget.active
              ? Tokens.cardPressScale
              : 1,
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

/// A line of a card: quiet words at the left and their number at the end, a
/// franchise's [season] before it.
class _ValueLine extends StatelessWidget {
  const _ValueLine({
    required this.height,
    required this.words,
    required this.value,
    this.season,
    this.fresh = false,
    this.wordRoom = 0,
  });

  final double height;
  final String words;

  /// The words say what is new for you, so they are green.
  final bool fresh;

  /// The room under which the number stands alone, without [words].
  final double wordRoom;
  final Widget? value;
  final int? season;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, room) => Row(
        children: [
          // the words end in dots before the number gives way
          Expanded(
            child: CapCentered(
              style: AppText.caption(Tokens.inkMuted),
              child: OneLineText(
                room.maxWidth < wordRoom ? '' : words,
                style: AppText.caption(fresh ? Tokens.live : Tokens.inkMuted),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: room.maxWidth),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (season case final season?) ...[
                    const SizedBox(width: Tokens.space1),
                    SeasonTag(season),
                  ],
                  const SizedBox(width: Tokens.space2),
                  ?value,
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// One of a Wide card's numbers, under its name.
class _NamedNumber extends StatelessWidget {
  const _NamedNumber({
    required this.name,
    required this.number,
    required this.season,
    required this.fresh,
  });

  final String name;

  /// The name says what is new for you, so it is green.
  final bool fresh;
  final Widget number;
  final int? season;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerRight,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // one height with or without the season's tag
        SizedBox(
          height: LibraryGridCard._lineHeight(MediaQuery.textScalerOf(context)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Tokens.space1,
            children: [
              if (season case final season?) SeasonTag(season),
              Text(
                name,
                style: AppText.caption(fresh ? Tokens.live : Tokens.inkMuted),
              ),
            ],
          ),
        ),
        number,
      ],
    ),
  );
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
        if (star) ...[
          ScoreTip(
            yours: true,
            child: ScoreStar(size: Tokens.text1, color: Tokens.pop),
          ),
          const SizedBox(width: Tokens.space1),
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
