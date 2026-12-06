import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/group_heading.dart';
import '../components/one_line_text.dart';
import '../components/message.dart';
import '../components/page_dim.dart';
import '../components/app_checkbox.dart';
import '../components/cover_image.dart';
import '../components/floating_panel.dart' show dropShadow;
import '../components/layer_fade.dart';
import '../components/presence.dart';
import '../components/hairline.dart';
import '../components/motion.dart';
import '../components/key_cap.dart';
import '../components/row_titles.dart';
import '../components/skeleton_lines.dart';
import '../components/smooth_scroll.dart';
import '../components/sweep_button.dart';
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
                      child: TapRegion(
                        groupId: QuickSearchField,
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
                                            Tokens.scrollbarWidth +
                                            Tokens.space1,
                                      ),
                                      child: _Results(
                                        state: state,
                                        search: search,
                                      ),
                                    ),
                                  ),
                                ),
                                _Footer(
                                  row: state.focus < state.rows.length
                                      ? state.rows[state.focus]
                                      : null,
                                ),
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
    var top = 0.0;
    final rows = state.rows;
    final typed = state.typing ? state.query : null;
    if (!state.typing) {
      children.add(const _GroupLabel('Recent'));
      top = Tokens.quickLabelHeight;
      if (state.recent.isEmpty) {
        children.add(
          const _Note('Type a title to search your list and all anime.'),
        );
      }
    }
    for (final (index, row) in rows.indexed) {
      children.add(
        ScoreFill(
          key: ValueKey(row.entryId ?? 'm${row.malId}'),
          malId: row.malId,
          pending: row.isScorePending,
          child: _ResultRow(
            row: row,
            typed: typed,
            focused: index == state.focus,
            onFocus: () => search.focusRow(index),
            onOpen: () => search.openRow(row),
            onTick: () => search.toggleComplete(row),
          ),
        ),
      );
    }
    if (state.typing) {
      // old rows stay while a new word is searched; skeletons only hold
      // the space when there is nothing to show or a page is coming
      if (state.searching && (rows.isEmpty || state.paging)) {
        children.addAll(
          List.generate(
            rows.isEmpty ? quickFirst : 3,
            (_) => const _SkeletonRow(),
          ),
        );
      }
      if (state.hasMore) {
        final left = state.ranked.length - state.shown;
        children.add(
          _ShowMore(
            label: left > 0 ? 'Show $left more' : 'Show more',
            focused: state.focus == rows.length,
            onFocus: () => search.focusRow(rows.length),
            onTap: search.loadMore,
          ),
        );
      }
      if (rows.isEmpty && !state.searching) {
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
    }
    return Stack(
      children: [
        // one highlight that glides to the row in focus
        if (state.itemCount > 0 && state.focus < state.itemCount)
          AnimatedPositioned(
            duration: chooseMotionDuration(context, Tokens.motionOpen),
            curve: Curves.easeOutCubic,
            left: Tokens.space2,
            right: Tokens.space2,
            top: top + state.focus * Tokens.quickRowHeight,
            height: Tokens.quickRowHeight,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Tokens.popWash,
                borderRadius: Tokens.wellCorners,
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tokens.quickLabelHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: GroupHeading(text),
        ),
      ),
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

/// What every row of the results shares: a spoken button, one height, a
/// pointer that moves the highlight to it, and a tap. The arrow keys keep
/// moving the highlight, so the row takes no keyboard focus of its own.
class _RowFrame extends StatefulWidget {
  const _RowFrame({
    required this.focused,
    required this.onFocus,
    required this.onTap,
    required this.children,
  });

  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  State<_RowFrame> createState() => _RowFrameState();
}

class _RowFrameState extends State<_RowFrame> with _KeepsInView<_RowFrame> {
  @override
  void didUpdateWidget(_RowFrame old) {
    super.didUpdateWidget(old);
    keepInView(now: widget.focused, was: old.focused);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onHover: (_) => point(focused: widget.focused, onFocus: widget.onFocus),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox(
            height: Tokens.quickRowHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
              child: Row(children: widget.children),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.row,
    required this.typed,
    required this.focused,
    required this.onFocus,
    required this.onOpen,
    required this.onTick,
  });

  final QuickRow row;

  /// The words typed, whose start in the name shows bold.
  final String? typed;
  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onOpen;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context) {
    final status = row.status;
    return _RowFrame(
      focused: focused,
      onFocus: onFocus,
      onTap: onOpen,
      children: [
        AppCheckbox(
          value: row.completed ? CheckValue.checked : CheckValue.empty,
          onChanged: (_) => onTick(),
        ),
        const SizedBox(width: Tokens.space3),
        CoverView(malId: row.malId, width: Tokens.quickCoverWidth),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: RowTitles(
            name: row.name,
            line: row.line,
            nameColor: row.onList ? Tokens.ink : Tokens.inkSoft,
            typed: typed,
          ),
        ),
        const SizedBox(width: Tokens.space3),
        // the one thing the list adds: a title on it says its status, a
        // title not on it says nothing
        if (status != null)
          SizedBox(
            width: Tokens.space5 * 4,
            child: Align(
              alignment: Alignment.centerRight,
              child: OneLineText(
                status.label,
                style: AppText.caption(Tokens.ink),
              ),
            ),
          ),
      ],
    );
  }
}

/// A row of the same shape while a search runs, so nothing pops in.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: Tokens.quickRowHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: Tokens.space4),
        child: Row(
          children: [
            SizedBox(width: Tokens.checkboxSize, height: Tokens.checkboxSize),
            SizedBox(width: Tokens.space3),
            CoverImage(width: Tokens.quickCoverWidth, loading: true),
            SizedBox(width: Tokens.space3),
            Expanded(child: SkeletonLines()),
          ],
        ),
      ),
    );
  }
}

/// Show more: a hairline with the count in it, not a button.
class _ShowMore extends StatelessWidget {
  const _ShowMore({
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
  Widget build(BuildContext context) {
    return _RowFrame(
      focused: focused,
      onFocus: onFocus,
      onTap: onTap,
      children: [
        const Expanded(child: Hairline()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          child: Text(
            label,
            style: AppText.label(focused ? Tokens.ink : Tokens.inkSoft),
          ),
        ),
        const Expanded(child: Hairline()),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.row});

  /// The highlighted row, for what Ctrl+Enter does to it.
  final QuickRow? row;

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
    final row = this.row;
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
              if (row != null) ...[
                const SizedBox(width: Tokens.space4),
                hint(
                  const ['Ctrl+Enter'],
                  !row.onList
                      ? 'Add'
                      : row.completed
                      ? 'Uncheck'
                      : 'Complete',
                ),
              ],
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
