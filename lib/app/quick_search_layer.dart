import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/group_heading.dart';
import '../components/message.dart';
import '../components/page_dim.dart';
import '../components/app_checkbox.dart';
import '../components/cover_image.dart';
import '../components/episode_column.dart';
import '../components/floating_panel.dart' show dropShadow;
import '../components/layer_fade.dart';
import '../components/presence.dart';
import '../components/hairline.dart';
import '../components/hover_mark.dart';
import '../components/key_cap.dart';
import '../components/row_titles.dart';
import '../components/skeleton_lines.dart';
import '../components/smooth_scroll.dart';
import '../components/sweep_button.dart';
import '../components/title_columns.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/quick_search.dart';
import '../shell/quick_search_field.dart';
import 'cover_view.dart';
import 'score_fill.dart';
import 'quick_search_providers.dart';

/// Quick search's results: the page dimmed and the panel hung from the
/// search field in the bar, which is where the words are typed. It opens from
/// the field or Ctrl K.
class QuickSearchLayer extends ConsumerStatefulWidget {
  const QuickSearchLayer({super.key, this.onOpen});

  /// A row was opened: go to its Detail page.
  final ValueChanged<QuickRow>? onOpen;

  @override
  ConsumerState<QuickSearchLayer> createState() => _QuickSearchLayerState();
}

class _QuickSearchLayerState extends ConsumerState<QuickSearchLayer> {
  final _scroll = SmoothScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(quickSearchProvider);
    final search = ref.read(quickSearchProvider.notifier);
    search.onOpenRow = widget.onOpen;
    return Presence(
      visible: state.open,
      spring: true,
      // no child while it leaves: the last panel stays until it is gone
      child: state.open
          ? _Open(state: state, search: search, scroll: _scroll)
          : null,
    );
  }
}

/// The dim and the panel, arriving on the [Presence] spring above them.
class _Open extends StatelessWidget {
  const _Open({
    required this.state,
    required this.search,
    required this.scroll,
  });

  final QuickState state;
  final QuickSearch search;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final shown = Presence.shownOf(context)!;
    final held = Presence.heldOf(context)!;
    return Stack(
      children: [
        // dims everything under the bar; a click on it closes the search
        Positioned.fill(
          child: FadeTransition(
            opacity: held,
            child: PageDim(onClose: search.close),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: LayoutBuilder(
            builder: (context, box) => ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (box.maxHeight - Tokens.space5).clamp(
                  0,
                  Tokens.quickPanelMaxHeight,
                ),
              ),
              child: SizedBox(
                width: QuickSearchField.openWidth(box.maxWidth),
                // grows from the field it hangs from
                child: AnimatedBuilder(
                  animation: shown,
                  builder: (context, child) => Transform.scale(
                    scale: lerpDouble(
                      Tokens.quickPanelGrowScale,
                      1,
                      shown.value,
                    )!,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                  child: LayerFade(
                    opacity: held,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        borderRadius: Tokens.wellBottomCorners,
                        boxShadow: dropShadow,
                      ),
                      child: ClipRRect(
                        borderRadius: Tokens.wellBottomCorners,
                        child: ColoredBox(
                          color: Tokens.panelFill,
                          child: Column(
                            // while typing the panel keeps one height, so the
                            // skeleton rows and the results do not resize it
                            mainAxisSize: state.typing
                                ? MainAxisSize.max
                                : MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Flexible(
                                fit: state.typing
                                    ? FlexFit.tight
                                    : FlexFit.loose,
                                child: SingleChildScrollView(
                                  controller: scroll,
                                  // the scrollbar lies over the right edge, so
                                  // the rows end before it and the status marks
                                  // stay clear of the thumb
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      right:
                                          Tokens.scrollbarWidth + Tokens.space1,
                                    ),
                                    child: _Results(
                                      state: state,
                                      search: search,
                                    ),
                                  ),
                                ),
                              ),
                              const _Footer(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state, required this.search});

  final QuickState state;
  final QuickSearch search;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    var index = 0;
    Widget rowFor(QuickRow row) {
      final at = index++;
      return ScoreFill(
        key: ValueKey(row.entryId ?? 'm${row.malId}'),
        malId: row.malId,
        pending: row.isScorePending,
        child: _ResultRow(
          row: row,
          focused: at == state.focus,
          onFocus: () => search.focusRow(at),
          onOpen: () => search.openRow(row),
          onTick: () => search.toggleComplete(row),
        ),
      );
    }

    if (!state.typing) {
      children.add(const _GroupLabel('Recent'));
      if (state.recent.isEmpty) {
        children.add(
          const _Note('Type a title to search your list and all anime.'),
        );
      }
      children.addAll(state.recent.map(rowFor));
    } else {
      final mine = state.shownMine;
      final online = state.shownOnline;
      if (mine.isNotEmpty) {
        children.add(const _GroupLabel('Your list'));
        children.addAll(mine.map(rowFor));
      }
      if (online.isNotEmpty || state.searching) {
        children.add(const _GroupLabel('All anime'));
        children.addAll(online.map(rowFor));
        // old rows stay while a new word is searched; skeletons only hold
        // the space when there is nothing to show or a page is coming
        if (state.searching && (online.isEmpty || state.paging)) {
          children.addAll(
            List.generate(
              online.isEmpty ? quickFirst : 3,
              (_) => const _SkeletonRow(),
            ),
          );
        }
      }
      if (mine.isEmpty && online.isEmpty && !state.searching) {
        children.add(
          _Note(
            state.failed
                ? 'The online search could not be reached.'
                : 'No titles match "${state.query}".',
          ),
        );
      } else if (state.failed && !state.searching) {
        children.add(const _Note('The online search could not be reached.'));
      }
      if (state.hasMore) {
        children.add(
          _LoadMore(
            label: '$quickPage more',
            focused: state.focus == state.rows.length,
            onFocus: () => search.focusRow(state.rows.length),
            onTap: search.loadMore,
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space4,
        Tokens.space4,
        Tokens.space4,
        Tokens.space1,
      ),
      child: GroupHeading(text),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Message(text, padding: const EdgeInsets.all(Tokens.space4));
}

/// Moving through the rows with the keys keeps the highlighted one in view,
/// scrolling only as far as it takes. The pointer never scrolls: the row
/// under it is in view already, and a list that moves under a still pointer
/// puts the next row under it, which would scroll again, all the way down.
mixin _KeepsInView<T extends StatefulWidget> on State<T> {
  var _pointed = false;

  void point({required bool focused, required VoidCallback onFocus}) {
    if (focused) return;
    _pointed = true;
    onFocus();
  }

  void keepInView({required bool now, required bool was}) {
    final pointed = _pointed;
    _pointed = false;
    if (!now || was || pointed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final edge in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(context, alignmentPolicy: edge);
      }
    });
  }
}

class _ResultRow extends StatefulWidget {
  const _ResultRow({
    required this.row,
    required this.focused,
    required this.onFocus,
    required this.onOpen,
    required this.onTick,
  });

  final QuickRow row;
  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onOpen;
  final VoidCallback onTick;

  @override
  State<_ResultRow> createState() => _ResultRowState();
}

class _ResultRowState extends State<_ResultRow> with _KeepsInView<_ResultRow> {
  // the pointer is on the checkbox: it takes the hover mark, the row gives it up
  bool _overBox = false;

  @override
  void didUpdateWidget(_ResultRow old) {
    super.didUpdateWidget(old);
    keepInView(now: widget.focused, was: old.focused);
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final focused = widget.focused;
    // a spoken button; the arrow keys keep moving the highlight, so the row
    // takes no keyboard focus of its own
    return Semantics(
      container: true,
      button: true,
      onTap: widget.onOpen,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (_) => point(focused: widget.focused, onFocus: widget.onFocus),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onOpen,
          // the same mark as every hover in the app
          child: HoverMark(
            on: focused && !_overBox,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space4,
                vertical: Tokens.space1,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final narrow =
                      constraints.maxWidth < EpisodeColumn.narrowBelow;
                  return Row(
                    children: [
                      AppCheckbox(
                        value: row.completed
                            ? CheckValue.checked
                            : CheckValue.empty,
                        onChanged: (_) => widget.onTick(),
                        onHover: (over) => setState(() => _overBox = over),
                      ),
                      const SizedBox(width: Tokens.space3),
                      CoverView(
                        malId: row.malId,
                        width: Tokens.quickCoverWidth,
                      ),
                      const SizedBox(width: Tokens.space3),
                      Expanded(child: _NameAndLine(row, narrow: narrow)),
                      const SizedBox(width: Tokens.space3),
                      // the highlighted row says what its keys do, in the
                      // place of its status
                      if (focused && !narrow)
                        _RowKeys(completed: row.completed)
                      else
                        TitleColumns(
                          count: row.count,
                          malScore: row.malScore,
                          narrow: narrow,
                          status: row.status,
                          loadingDetails:
                              row.isLoadingDetails || row.isScorePending,
                          notLinked: row.isNotLinked,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The keys of the highlighted row: Enter opens it, Ctrl+Enter ticks it.
class _RowKeys extends StatelessWidget {
  const _RowKeys({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    Widget hint(String keys, String words) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KeyCaps(keys),
        const SizedBox(width: Tokens.space2),
        Text(words, style: AppText.caption(Tokens.inkMuted)),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        hint('Enter', 'Open'),
        const SizedBox(width: Tokens.space4),
        hint('Ctrl+Enter', completed ? 'Uncheck' : 'Complete'),
      ],
    );
  }
}

class _NameAndLine extends StatelessWidget {
  const _NameAndLine(this.row, {required this.narrow});

  final QuickRow row;
  final bool narrow;

  @override
  Widget build(BuildContext context) => RowTitles(
    name: row.name,
    line: row.line,
    nameColor: row.onList ? Tokens.ink : Tokens.inkSoft,
    withScore:
        narrow &&
        !row.isNotLinked &&
        !row.isLoadingDetails &&
        !row.isScorePending,
    malScore: row.malScore,
  );
}

/// A row of the same shape while a search runs, so nothing pops in.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: Tokens.space4,
        vertical: Tokens.space1,
      ),
      child: Row(
        children: [
          SizedBox(width: Tokens.checkboxSize, height: Tokens.checkboxSize),
          SizedBox(width: Tokens.space3),
          CoverImage(width: Tokens.quickCoverWidth, loading: true),
          SizedBox(width: Tokens.space3),
          Expanded(child: SkeletonLines()),
        ],
      ),
    );
  }
}

/// Load more: a hairline with the count in it, not a button.
class _LoadMore extends StatefulWidget {
  const _LoadMore({
    required this.label,
    required this.focused,
    required this.onFocus,
    required this.onTap,
  });

  final String label;
  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onTap;

  @override
  State<_LoadMore> createState() => _LoadMoreState();
}

class _LoadMoreState extends State<_LoadMore> with _KeepsInView<_LoadMore> {
  bool _hovered = false;

  @override
  void didUpdateWidget(_LoadMore old) {
    super.didUpdateWidget(old);
    keepInView(now: widget.focused, was: old.focused);
  }

  @override
  Widget build(BuildContext context) {
    final lit = widget.focused || _hovered;
    return Semantics(
      container: true,
      button: true,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        onHover: (_) => point(focused: widget.focused, onFocus: widget.onFocus),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: HoverMark(
            on: lit,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space4,
                vertical: Tokens.space3,
              ),
              child: Row(
                children: [
                  const Expanded(child: Hairline()),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Tokens.space3,
                    ),
                    child: Text(
                      widget.label,
                      style: AppText.label(lit ? Tokens.ink : Tokens.inkSoft),
                    ),
                  ),
                  const Expanded(child: Hairline()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    Widget hint(List<String> keys, String words) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final key in keys) ...[
          KeyCaps(key),
          const SizedBox(width: Tokens.space1),
        ],
        const SizedBox(width: Tokens.space1),
        Text(words, style: AppText.caption(Tokens.inkMuted)),
      ],
    );
    return ColoredBox(
      color: Tokens.ground,
      child: SizedBox(
        height: Tokens.quickFooterHeight,
        child: Padding(
          padding: const EdgeInsets.only(
            left: Tokens.space4,
            right: Tokens.space3,
          ),
          child: Row(
            children: [
              hint(const ['↑', '↓'], 'Move'),
              const SizedBox(width: Tokens.space4),
              hint(const ['Enter'], 'Open'),
              const Spacer(),
              // search by screenshot is not built yet, so this does nothing
              SweepButton(label: 'Screenshot', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
  }
}
