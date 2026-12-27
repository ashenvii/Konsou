import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/foot_room.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/smooth_scroll.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/letters.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'grid_layout.dart';
import 'list_columns.dart';
import 'scroll_to_lit.dart';
import '../../components/touch_target.dart';

const _stripGutter = LetteredRows.stripGutter;

/// Library rows under letter headings, with the letter strip and its jumps.
class LetteredRows extends ConsumerStatefulWidget {
  const LetteredRows({
    super.key,
    required this.rows,
    required this.layout,
    required this.itemBuilder,
    this.letters = letterHeadings,
    this.rowHeight = Tokens.listRowHeight + ListColumns.rowGap,
    this.gridDisplay = const GridDisplay(),
    this.topInset = const AlwaysStoppedAnimation(0),
    this.restart,
  });

  /// A new one sends the rows back to the top, as a new filter does.
  final Object? restart;

  /// Room the letter strip takes at the right of the rows.
  static const stripGutter = Tokens.space5 + Tokens.space2;

  final List<LibraryRow> rows;
  final LibraryLayout layout;
  final Widget Function(BuildContext context, LibraryRow row) itemBuilder;

  /// The headings in the order the rows run, Z first for Z to A.
  final List<String> letters;

  /// What a list row takes down the list, its gap under it included.
  final double rowHeight;

  /// What a grid card shows and how many go across.
  final GridDisplay gridDisplay;

  /// Room above the first heading for the page's top, which the rows scroll
  /// under. It moves without the rows being built again.
  final ValueListenable<double> topInset;

  @override
  ConsumerState<LetteredRows> createState() => _LetteredRowsState();
}

class _LetteredRowsState extends ConsumerState<LetteredRows> {
  // the view's, from the SmoothScroll it is built in
  ScrollController? _scroll;

  var _offsets = <String, double>{};

  void _jump(String letter) {
    final controller = _scroll;
    if (_offsets.isEmpty || controller == null || !controller.hasClients) {
      return;
    }
    final from = widget.letters.indexOf(letter);
    final target = widget.letters
        .skip(from < 0 ? 0 : from)
        .firstWhere(_offsets.containsKey, orElse: () => _offsets.keys.last);
    // the letter lands just under the top
    controller.jumpTo(
      min(_offsets[target]!, controller.position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(libraryLetterJumpProvider, (_, request) {
      if (request != null) _jump(request.letter);
    });
    final groups = groupByLetter(widget.rows, order: widget.letters);
    final grid = widget.layout.isGrid;
    final edges = grid
        ? PageFrame.content
        : ListColumns(const ListDisplay(), isPhone(context)).pagePadding;
    return SmoothScroll(
      restart: widget.restart,
      coveredTop: widget.topInset,
      builder: (context, scroll) => LayoutBuilder(
        builder: (context, constraints) {
          _scroll = scroll;
          final layout = GridLayout.of(
            context,
            pageWidth: constraints.maxWidth,
            beside: _stripGutter,
            display: widget.gridDisplay,
          );
          // each group is its heading, its rows, then a gap
          double extent(int count) {
            final lines = grid ? (count / layout.columns).ceil() : count;
            final lineHeight = grid ? layout.cardHeight : widget.rowHeight;
            final between = grid ? GridLayout.rowGap * (lines - 1) : 0;
            return TouchTarget.keyHeight +
                lines * lineHeight +
                between +
                Tokens.space5;
          }

          var at = 0.0;
          _offsets = {};
          for (final group in groups) {
            _offsets[group.letter] = at;
            at += extent(group.rows.length);
          }
          // an index counts the rows in the groups' order
          ({double top, double height}) findPlace(int index) {
            var left = index;
            for (final group in groups) {
              if (left >= group.rows.length) {
                left -= group.rows.length;
                continue;
              }
              return (
                top:
                    widget.topInset.value +
                    _offsets[group.letter]! +
                    TouchTarget.keyHeight +
                    (grid ? layout.findTop(left) : left * widget.rowHeight),
                height: grid ? layout.cardHeight : widget.rowHeight,
              );
            }
            throw RangeError.index(index, widget.rows);
          }

          return Stack(
            children: [
              ScrollToLit(
                rows: [for (final group in groups) ...group.rows],
                controller: scroll,
                coveredTop: widget.topInset,
                findPlace: findPlace,
                child: CustomScrollView(
                  controller: scroll,
                  // rows a screen either side are built, so they load ahead
                  scrollCacheExtent: const ScrollCacheExtent.viewport(1),
                  slivers: [
                    TopRoom(widget.topInset),
                    for (final group in groups)
                      SliverPadding(
                        // room on the right for the letter strip
                        padding: EdgeInsets.only(
                          left: edges.left,
                          right: edges.right + _stripGutter,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                // on the page's edge where the rows pass it
                                padding: EdgeInsets.only(
                                  left: PageFrame.content.left - edges.left,
                                ),
                                child: _Heading(group.letter),
                              ),
                            ),
                            if (grid)
                              SliverGrid.builder(
                                gridDelegate: layout.delegate,
                                itemCount: group.rows.length,
                                itemBuilder: (context, index) => widget
                                    .itemBuilder(context, group.rows[index]),
                              )
                            else
                              SliverFixedExtentList.builder(
                                itemExtent: widget.rowHeight,
                                itemCount: group.rows.length,
                                itemBuilder: (context, index) => widget
                                    .itemBuilder(context, group.rows[index]),
                              ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: Tokens.space5),
                            ),
                          ],
                        ),
                      ),
                    // the last group ends with a gap of its own
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: max(0.0, FootRoom.of(context) - Tokens.space5),
                      ),
                    ),
                  ],
                ),
              ),
              ValueListenableBuilder(
                valueListenable: widget.topInset,
                builder: (context, top, strip) => Positioned(
                  top: top,
                  // over the search key; on its side the key stands clear of
                  // it
                  bottom: isPhoneOnSide(context)
                      ? Tokens.space2
                      : max(Tokens.space2, FootRoom.of(context)),
                  // left of the scrollbar, which sits against the window edge
                  right: Tokens.scrollbarWidth + Tokens.space1,
                  child: strip!,
                ),
                child: LayoutBuilder(
                  builder: (context, room) => Align(
                    alignment: Alignment.centerRight,
                    // a short window shrinks the strip instead of overflowing
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _Strip(
                        letters: widget.letters,
                        // a phone's strip gives up its gaps before its size
                        tight:
                            isPhone(context) &&
                            room.maxHeight < Tokens.letterStripHeight,
                        present: {for (final group in groups) group.letter},
                        onLetter: _jump,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The room over the first row of a Library scroll view, which only takes its
/// own height again as [height] moves.
class TopRoom extends StatelessWidget {
  const TopRoom(this.height, {super.key});

  final ValueListenable<double> height;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: ValueListenableBuilder(
      valueListenable: height,
      builder: (context, height, _) => SizedBox(height: height),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: TouchTarget.keyHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          header: true,
          child: Text(
            letter,
            semanticsLabel: formatLetterLabel(letter),
            style: AppText.heading,
          ),
        ),
      ),
    );
  }
}

class _Strip extends StatefulWidget {
  const _Strip({
    required this.letters,
    required this.tight,
    required this.present,
    required this.onLetter,
  });

  final List<String> letters;

  /// No room between the letters, so a short phone shrinks them less.
  final bool tight;
  final Set<String> present;
  final ValueChanged<String> onLetter;

  @override
  State<_Strip> createState() => _StripState();
}

class _StripState extends State<_Strip> {
  ({String letter, double centre})? _probe;

  void _point(PointerEvent event, {required bool scroll}) {
    final height = (context.findRenderObject()! as RenderBox).size.height;
    final letters = widget.letters;
    final slot = height / letters.length;
    final index = (event.localPosition.dy / slot).floor().clamp(
      0,
      letters.length - 1,
    );
    final letter = letters[index];
    setState(() => _probe = (letter: letter, centre: (index + 0.5) * slot));
    if (scroll) widget.onLetter(letter);
  }

  @override
  Widget build(BuildContext context) {
    final probe = _probe;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _point(event, scroll: true),
      onPointerMove: (event) => _point(event, scroll: true),
      onPointerHover: (event) => _point(event, scroll: false),
      onPointerUp: (_) => setState(() => _probe = null),
      onPointerCancel: (_) => setState(() => _probe = null),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onExit: (_) => setState(() => _probe = null),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final letter in widget.letters)
                  Semantics(
                    button: true,
                    label: formatLetterLabel(letter),
                    excludeSemantics: true,
                    onTap: widget.present.contains(letter)
                        ? () => widget.onLetter(letter)
                        : null,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: Tokens.space2,
                        vertical: widget.tight ? 0 : Tokens.space1,
                      ),
                      child: Text(
                        letter,
                        style: AppText.caption(
                          probe?.letter == letter
                              ? Tokens.pop
                              : (widget.present.contains(letter)
                                    ? Tokens.inkSoft
                                    : Tokens.inkMuted),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (probe != null)
              Positioned(
                left: 0,
                top: probe.centre,
                child: FractionalTranslation(
                  // fully to the left of the strip, centred on the pointer
                  translation: const Offset(-1, -0.5),
                  child: _Bubble(probe.letter),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: Tokens.space2),
      child: ColoredBox(
        color: Tokens.popFill,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Tokens.space4,
            vertical: Tokens.space2,
          ),
          child: Text(
            letter,
            style: AppText.heading.copyWith(color: Tokens.onPop),
          ),
        ),
      ),
    );
  }
}
