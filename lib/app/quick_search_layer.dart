import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/cap_centered_text.dart';
import '../components/close_only_guard.dart';
import '../components/group_heading.dart';
import '../components/message.dart';
import '../components/page_dim.dart';
import '../components/app_checkbox.dart';
import '../components/app_popover.dart';
import '../components/back_guard.dart';
import '../components/find_field.dart';
import '../screens/library/library_row_menu.dart';
import 'shown_entries.dart';
import '../components/icon_square_button.dart';
import '../components/touch_target.dart';
import '../icons/app_icons.dart';
import '../components/cover_image.dart';
import '../components/floating_panel.dart' show dropShadow;
import '../components/layer_fade.dart';
import '../components/presence.dart';
import '../components/key_cap.dart';
import '../components/row_titles.dart';
import '../components/status_chip.dart';
import '../components/arrive_in.dart';
import '../components/skeleton.dart';
import '../components/skeleton_lines.dart';
import '../components/smooth_scroll.dart';
import '../components/row_glide.dart';
import '../design/text_styles.dart';
import '../components/text_action.dart';
import '../design/tokens.dart';
import '../library/entry_status.dart';
import '../library/quick_search.dart';
import '../shell/phone_opened_page.dart';
import '../shell/quick_search_field.dart';
import 'cover_view.dart';
import 'providers.dart';
import 'score_fill.dart';
import 'quick_search_providers.dart';

/// Quick search's results: the page dimmed and the panel hung from the
/// search field in the bar, which is where the words are typed. It opens from
/// the field or Ctrl K. On a phone it is a page with a field of its own.
class QuickSearchLayer extends ConsumerStatefulWidget {
  const QuickSearchLayer({super.key, this.onOpen});

  /// A row was opened: go to its Detail page.
  final ValueChanged<QuickRow>? onOpen;

  @override
  ConsumerState<QuickSearchLayer> createState() => _QuickSearchLayerState();
}

class _QuickSearchLayerState extends ConsumerState<QuickSearchLayer> {
  final _scroll = SmoothScrollController();

  // what it shows, kept while it leaves, and how often it was opened, so the
  // phone's page starts with an empty field each time
  var _shown = const QuickState();
  var _openings = 0;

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
    if (state.open) {
      if (!_shown.open) _openings++;
      _shown = state;
    }
    final page = TouchTarget.active
        ? _PhoneSearch(
            key: ValueKey(_openings),
            open: state.open,
            state: _shown,
            search: search,
            scroll: _scroll,
          )
        : null;
    if (!state.open) _shown = _shown.copyWith(open: false);
    return Presence(
      visible: state.open,
      spring: true,
      child:
          page ??
          BackGuard(
            // off while it leaves
            on: state.open,
            onBack: search.escape,
            child: _Open(state: _shown, search: search, scroll: _scroll),
          ),
    );
  }
}

/// The search as a page of its own on a phone: a key back and the field over
/// the results, over everything else. It fades in on the [Presence] above.
class _PhoneSearch extends StatelessWidget {
  const _PhoneSearch({
    super.key,
    required this.open,
    required this.state,
    required this.search,
    required this.scroll,
  });

  /// Off while it leaves.
  final bool open;
  final QuickState state;
  final QuickSearch search;
  final SmoothScrollController scroll;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Presence.heldOf(context)!,
    alwaysIncludeSemantics: true,
    child: BackGuard(
      on: open,
      onBack: search.close,
      child: BlockSemantics(
        child: PhoneOpenedPage(
          onBack: search.close,
          title: FindField(
            initial: '',
            hint: 'Your list and all anime',
            width: double.infinity,
            closeWhenEmpty: false,
            onChanged: search.setQuery,
            onClose: search.close,
          ),
          child: SingleChildScrollView(
            controller: scroll,
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom + Tokens.space4,
            ),
            child: _Results(state: state, search: search),
          ),
        ),
      ),
    ),
  );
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
  final SmoothScrollController scroll;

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
            // the dim hides the page from a screen reader from the first
            // frame, not once it is visible
            alwaysIncludeSemantics: true,
            child: PageDim(onClose: search.close, blocksSemantics: true),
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
                              // the panel is as tall as its rows, up to the window
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: SingleChildScrollView(
                                    controller: scroll,
                                    // the scrollbar lies in the margin beside
                                    // the highlight, clear of what the rows hold
                                    child: _Results(
                                      state: state,
                                      search: search,
                                    ),
                                  ),
                                ),
                                _Footer(
                                  row:
                                      !_holding(state) &&
                                          state.focus < state.rows.length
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

/// Whether skeleton rows hold the list: the words typed have no answer yet.
/// An answer already in, like the list's own titles for a short word, shows
/// at once with no skeleton.
bool _holding(QuickState state) =>
    state.typing && (state.waiting || (state.searching && state.rows.isEmpty));

class _Results extends StatefulWidget {
  const _Results({required this.state, required this.search});

  final QuickState state;
  final QuickSearch search;

  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  // the skeleton has been up long enough to be seen, so the rows that
  // replace it arrive; an answer quicker than the skeleton's wait just shows
  Timer? _seenTimer;
  var _seen = false;
  var _arrive = false;

  @override
  void initState() {
    super.initState();
    if (_holding(widget.state)) _startSeen();
  }

  void _startSeen() {
    _seen = false;
    _seenTimer?.cancel();
    _seenTimer = Timer(Tokens.skeletonWait, () => _seen = true);
  }

  @override
  void didUpdateWidget(_Results old) {
    super.didUpdateWidget(old);
    final was = _holding(old.state);
    final now = _holding(widget.state);
    if (!was && now) {
      _arrive = false;
      _startSeen();
    } else if (was && !now) {
      _seenTimer?.cancel();
      _arrive = _seen;
    } else if (!now && old.state.query != widget.state.query) {
      // a new word answered at once: its rows show, they do not arrive
      _arrive = false;
    }
  }

  @override
  void dispose() {
    _seenTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final search = widget.search;
    final children = <Widget>[];
    final holding = _holding(state);
    final rows = holding ? const <QuickRow>[] : state.rows;
    final typed = state.typing ? state.rankedFor : null;
    if (!state.typing) {
      children.add(
        _GroupLabel(
          'Recent',
          onClear: rows.isEmpty ? null : search.clearRecent,
        ),
      );
      if (rows.isEmpty) {
        children.add(
          const _Note('Type a title to search your list and all anime.'),
        );
      }
    }
    for (final (index, row) in rows.indexed) {
      children.add(
        ArriveIn(
          key: ValueKey(row.key),
          arrive: _arrive,
          order: index,
          child: ScoreFill(
            malId: row.malId,
            pending: row.isScorePending,
            child: _ResultRow(
              row: row,
              typed: typed,
              // no arrow keys on a phone, so no row is lit
              focused: !TouchTarget.active && index == state.focus,
              onFocus: () => search.focusRow(index),
              onOpen: () => search.openRow(row),
              onTick: () => search.toggleComplete(row),
              onAdd: (status) => search.setStatus(row, status),
              onMenu: search.menuChanged,
              menuAsked: search.menuAsked,
            ),
          ),
        ),
      );
    }
    if (state.typing) {
      // until the words typed have their answer, skeleton rows hold the
      // list, so old rows never stand in for new ones and nothing flashes
      if (holding) {
        children.addAll(
          List.generate(quickSkeletons, (_) => const _SkeletonRow()),
        );
      } else if (rows.isEmpty && !state.searching) {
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
    // the rows share one highlight that glides to the row in focus
    return RowGlideScope(
      inset: RowGlideScope.panelInset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

// the room kept for a row's status well: open to its longest word where rows
// light up, shut and as wide as a finger on a phone
double _statusWidth(BuildContext context) => TouchTarget.active
    ? Tokens.touchTarget
    : StatusChip.widest(MediaQuery.textScalerOf(context));

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text, {this.onClear});

  final String text;

  /// Puts a Clear key at the label's end.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tokens.controlHeight + Tokens.space2,
      child: Padding(
        // Clear's word ends where Esc does, its face where the rows' does
        padding: EdgeInsets.only(
          left: Tokens.space4,
          right: onClear == null ? Tokens.space4 : Tokens.space1,
        ),
        child: Row(
          children: [
            Expanded(child: GroupHeading(text)),
            if (onClear case final clear?)
              TextAction(label: 'Clear', quiet: true, onPressed: clear),
          ],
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
    this.onContextMenu,
  });

  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onTap;

  /// A right click, told where.
  final ValueChanged<Offset>? onContextMenu;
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
          onSecondaryTapUp: widget.onContextMenu == null
              ? null
              : (details) => widget.onContextMenu!(details.globalPosition),
          child: RowGlide(
            on: widget.focused,
            child: SizedBox(
              height: Tokens.quickRowHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
                child: Row(children: widget.children),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends ConsumerStatefulWidget {
  const _ResultRow({
    required this.row,
    required this.typed,
    required this.focused,
    required this.onFocus,
    required this.onOpen,
    required this.onTick,
    required this.onAdd,
    required this.onMenu,
    required this.menuAsked,
  });

  final QuickRow row;

  /// The words typed, whose start in the name shows bold.
  final String? typed;
  final bool focused;
  final VoidCallback onFocus;
  final VoidCallback onOpen;
  final VoidCallback onTick;

  /// A status picked in the panel of a title not on the list.
  final ValueChanged<EntryStatus> onAdd;

  /// The Library's panel opened or closed, with what closes it.
  final void Function(bool open, VoidCallback close) onMenu;

  /// Tells when the Menu key was pressed; the highlighted row opens its panel.
  final Listenable menuAsked;

  @override
  ConsumerState<_ResultRow> createState() => _ResultRowState();
}

class _ResultRowState extends ConsumerState<_ResultRow> {
  PopoverHandle? _handle;

  // where the cover lies in the row, so the panel opens beside it as on a
  // grid card
  static Rect _coverOf(Rect item) => Rect.fromLTWH(
    item.left + Tokens.space4 + Tokens.checkboxSize + Tokens.space3,
    item.top +
        (Tokens.quickRowHeight - CoverImage.heightFor(Tokens.quickCoverWidth)) /
            2,
    Tokens.quickCoverWidth,
    CoverImage.heightFor(Tokens.quickCoverWidth),
  );

  @override
  void initState() {
    super.initState();
    widget.menuAsked.addListener(_asked);
  }

  @override
  void dispose() {
    widget.menuAsked.removeListener(_asked);
    super.dispose();
  }

  void _asked() {
    if (widget.focused) _openPanel();
  }

  // where the status and the three dots end in the row, from its top to its
  // foot
  static Rect _endOf(Rect item) => Rect.fromLTRB(
    item.right - Tokens.space4 - Tokens.controlHeight,
    item.top,
    item.right - Tokens.space4,
    item.bottom,
  );

  // beside the cover, or [atEnd] under the row's own controls
  void _openPanel({bool atEnd = false}) {
    final handle = _handle;
    if (handle == null) return;
    openQuickPanel(
      context,
      handle,
      grid: false,
      coverOf: _coverOf,
      endOf: atEnd ? _endOf : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // the entry as shown: a press not saved yet shows at once, and a title
    // found online shows on the list once its add is saved
    final shown = ref.watch(
      shownEntryProvider.select((map) => findShownRow(map.value, widget.row)),
    );
    final row = shown == null
        ? widget.row
        : widget.row.withProgress(shown.status, shown.episodes, shown.score);
    // a title not on the list opens the same panel, which adds it when a
    // status is picked; its key stays the same once it is on the list, and
    // once its add is saved the panel edits the entry it made
    final added = row.entry == null ? shown : null;
    return LibraryRowMenu(
      row: row.libraryRow ?? buildPanelRow(row, added: added),
      menuKey: ValueKey(row.key),
      onAdd: row.entry == null && added == null ? widget.onAdd : null,
      grid: false,
      coverOf: _coverOf,
      onOpen: (_) => widget.onOpen(),
      // a click in the panel or its dim is not a click outside the search
      insideRegion: QuickSearchField,
      onOpenChanged: (open, handle) => widget.onMenu(open, handle.close),
      builder: (context, handle, held) {
        _handle = handle;
        return _frame(row, handle);
      },
    );
  }

  Widget _frame(QuickRow row, PopoverHandle? handle) {
    final status = row.status;
    return _RowFrame(
      focused: widget.focused,
      onFocus: widget.onFocus,
      onTap: widget.onOpen,
      onContextMenu: handle == null ? null : (_) => _openPanel(),
      children: [
        CloseOnlyGuard(
          child: AppCheckbox(
            value: status == EntryStatus.completed
                ? CheckValue.checked
                : CheckValue.empty,
            onChanged: (_) => widget.onTick(),
            completes: true,
            // the gap beside the box takes the tap too
            zone: const Size(
              Tokens.checkboxSize + Tokens.space3,
              Tokens.controlHeight,
            ),
            alignment: Alignment.centerLeft,
          ),
        ),
        CoverView(
          malId: row.malId,
          width: Tokens.quickCoverWidth,
          pictureUrl: row.pictureUrl,
        ),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: RowTitles(
            name: HiddenTitles.nameFor(ref, row.malId, row.name),
            line: row.line,
            withScore: row.malId != null,
            malScore: row.malScore ?? row.entry?.malScore,
            yourScore: row.entry?.score,
            typed: widget.typed,
          ),
        ),
        const SizedBox(width: Tokens.space3),
        // every row ends in a status well that opens to its word on the
        // highlighted row; a title not on the list has a ringed plus
        SizedBox(
          width: _statusWidth(context),
          child: Align(
            alignment: Alignment.centerRight,
            child: StatusChip(
              status: status,
              open: widget.focused,
              onPressed: () => _openPanel(atEnd: true),
            ),
          ),
        ),
        // on a phone the well opens the same panel, and the name needs the room
        if (handle != null && !TouchTarget.active) ...[
          const SizedBox(width: Tokens.space2),
          // the panel's key shows on the highlighted row (always on touch)
          // and keeps its place on the others so nothing shifts
          Visibility(
            visible: widget.focused || handle.isOpen || TouchTarget.active,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: IconSquareButton(
              icon: AppIcons.more,
              label: 'More',
              selected: handle.isOpen,
              onPressed: () => _openPanel(atEnd: true),
            ),
          ),
        ],
      ],
    );
  }
}

/// A row of the same shape while a search runs, so nothing pops in: a faint
/// ring where the checkbox goes, the cover, the title and its small line
/// shaped like text, and a faint well where the status goes.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tokens.quickRowHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
        child: Row(
          children: [
            Container(
              width: Tokens.checkboxSize,
              height: Tokens.checkboxSize,
              decoration: BoxDecoration(
                borderRadius: Tokens.checkboxCorners,
                border: Border.all(
                  color: Tokens.panelEdge,
                  width: Tokens.checkboxRing,
                ),
              ),
            ),
            const SizedBox(width: Tokens.space3),
            const CoverImage(width: Tokens.quickCoverWidth, loading: true),
            const SizedBox(width: Tokens.space3),
            const Expanded(child: SkeletonLines()),
            const SizedBox(width: Tokens.space3),
            SizedBox(
              width: _statusWidth(context),
              child: const Align(
                alignment: Alignment.centerRight,
                child: Skeleton(
                  width: Tokens.statusChipHeight,
                  height: Tokens.statusChipHeight,
                  radius: Tokens.checkboxRadius,
                ),
              ),
            ),
            // the room the three dots take on a result row
            if (!TouchTarget.active)
              const SizedBox(width: Tokens.space2 + Tokens.controlHeight),
          ],
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.row});

  /// The highlighted row, for what Ctrl+Enter does to it.
  final QuickRow? row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget hint(List<String> keys, String words) => SizedBox(
      height: Tokens.text4,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final key in keys) ...[
            KeyCaps(key),
            const SizedBox(width: Tokens.space1),
          ],
          const SizedBox(width: Tokens.space1),
          CapCenteredText(words, style: AppText.caption(Tokens.inkMuted)),
        ],
      ),
    );
    final row = this.row;
    // the entry shown, which the rows may not have read yet
    final shown = row == null
        ? null
        : ref.watch(
            shownEntryProvider.select((map) => findShownRow(map.value, row)),
          );
    final status = shown?.status ?? row?.status;
    return ColoredBox(
      color: Tokens.ground,
      child: SizedBox(
        height: Tokens.quickFooterHeight,
        child: Padding(
          padding: const EdgeInsets.only(
            left: Tokens.space4,
            right: Tokens.space4,
          ),
          child: Row(
            children: [
              // in a narrow window the last hints go, whole, rather than
              // being cut through
              Expanded(
                child: SizedBox(
                  height: Tokens.text4,
                  child: Wrap(
                    clipBehavior: Clip.hardEdge,
                    spacing: Tokens.space4,
                    runSpacing: Tokens.space4,
                    children: [
                      hint(const ['↑', '↓'], 'Move'),
                      hint(const ['Enter'], 'Open'),
                      if (row != null)
                        hint(
                          const ['Ctrl+Enter'],
                          !row.onList && shown == null
                              ? 'Add'
                              : status == EntryStatus.completed
                              ? 'Uncheck'
                              : 'Complete',
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
