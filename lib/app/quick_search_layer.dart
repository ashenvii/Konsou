import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/cap_centered_text.dart';
import '../components/close_only_guard.dart';
import '../components/group_heading.dart';
import '../components/lamp.dart';
import '../components/message.dart';
import '../components/page_dim.dart';
import '../components/app_checkbox.dart';
import '../components/app_popover.dart';
import '../components/back_guard.dart';
import '../components/choice_key.dart';
import '../components/phone_window.dart';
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
import '../components/press_wash.dart';
import '../components/row_glide.dart';
import '../design/text_styles.dart';
import '../components/text_action.dart';
import '../design/tokens.dart';
import '../library/count_format.dart';
import '../library/entry_status.dart';
import '../library/library_filter.dart';
import '../library/library_row.dart';
import '../library/quick_search.dart';
import '../library/row_labels.dart';
import '../library/search_filter.dart';
import '../screens/library/library_filters.dart';
import '../screens/search/search_filters.dart';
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

/// The search as a page of its own on a phone: a key back, the field and the
/// keys that narrow it over the results, over everything else. On its side
/// those keys stand beside the field, and the filters beside the results. It
/// fades in on the [Presence] above.
class _PhoneSearch extends StatefulWidget {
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
  State<_PhoneSearch> createState() => _PhoneSearchState();
}

class _PhoneSearchState extends State<_PhoneSearch> {
  // the filters stand beside the results
  var _beside = false;

  // it stands elsewhere on a phone's side, and keeps its words there
  final _field = GlobalKey();

  void _closeBeside() => setState(() => _beside = false);

  // turned upright they are a sheet
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (hasFilterSheet(context)) _beside = false;
  }

  // other rows start at their top
  @override
  void didUpdateWidget(_PhoneSearch old) {
    super.didUpdateWidget(old);
    final was = old.state;
    final now = widget.state;
    if (was.query == now.query &&
        was.filter == now.filter &&
        was.order == now.order) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.scroll.hasClients) widget.scroll.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final _PhoneSearch(:open, :state, :search, :scroll) = widget;
    final field = FindField(
      key: _field,
      initial: '',
      hint: 'Your list and all anime',
      width: double.infinity,
      height: Tokens.touchTarget,
      closeWhenEmpty: false,
      onChanged: search.setQuery,
      onClose: search.close,
    );
    final filters = _FilterKeys(
      state: state,
      search: search,
      isBeside: _beside,
      onBeside: () => setState(() => _beside = !_beside),
    );
    final onSide = isPhoneOnSide(context);
    return FadeTransition(
      opacity: Presence.heldOf(context)!,
      alwaysIncludeSemantics: true,
      child: BackGuard(
        on: open,
        onBack: search.close,
        child: BlockSemantics(
          child: PhoneOpenedPage(
            onBack: search.close,
            title: onSide
                ? LayoutBuilder(
                    builder: (context, room) => Row(
                      children: [
                        Expanded(child: field),
                        const SizedBox(width: Tokens.space2),
                        ConstrainedBox(
                          // large text never leaves the field without room
                          constraints: BoxConstraints(
                            maxWidth: room.maxWidth * _filtersShare,
                          ),
                          child: filters,
                        ),
                      ],
                    ),
                  )
                : field,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!onSide)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: Tokens.space1,
                    ),
                    child: filters,
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        right: _beside ? Tokens.filterPanelWidth : 0,
                        child: _Results(
                          state: state,
                          search: search,
                          scroll: scroll,
                          beside: _beside ? Tokens.filterPanelWidth : 0,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 0,
                        width: Tokens.filterPanelWidth,
                        child: BackGuard(
                          on: _beside,
                          onBack: _closeBeside,
                          child: SideFilters(
                            open: _beside,
                            child: SearchFilters(onDone: _closeBeside),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // the most of the heading the filters take on its side
  static const _filtersShare = 0.6;
}

/// What a phone's search is narrowed to: the key to every filter, then one
/// for each of the most used, those that are on garnet, in a row that swipes
/// where they do not fit.
class _FilterKeys extends StatelessWidget {
  const _FilterKeys({
    required this.state,
    required this.search,
    required this.isBeside,
    required this.onBeside,
  });

  final QuickState state;
  final QuickSearch search;
  final bool isBeside;

  /// Opens the filters beside the results, or closes them.
  final VoidCallback onBeside;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: isPhoneOnSide(context)
        ? EdgeInsets.zero
        : const EdgeInsets.symmetric(horizontal: Tokens.space4),
    child: Row(
      spacing: Tokens.space2,
      children: [
        SearchFilterKey(
          count: countSearchFilters(state),
          isBeside: isBeside,
          onBeside: onBeside,
        ),
        for (final each in QuickFilter.values)
          if (each == QuickFilter.all)
            ChoiceKey.chip(
              label: each.label,
              on: countSearchFilters(state) == 0,
              onPressed: search.clearFilters,
            )
          else
            ChoiceKey.chip(
              label: each.label,
              on: each.isOn(state.filter),
              onPressed: () => search.setFilter(each.press(state.filter)),
            ),
      ],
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
    state.asking && (state.waiting || (state.searching && state.rows.isEmpty));

/// The rows of a search with their headings. With a [scroll] it scrolls by
/// itself and draws only the rows on screen, since a phone's search can hold
/// thousands.
class _Results extends StatefulWidget {
  const _Results({
    required this.state,
    required this.search,
    this.scroll,
    this.beside = 0,
  });

  final QuickState state;
  final QuickSearch search;
  final ScrollController? scroll;

  /// How much of the window's width something beside the rows takes.
  final double beside;

  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  // the least width a row on a phone reads well at, with ordinary text
  static const _nameRoom = 240.0;

  // the rows that arrive one after another; the ones under them are not on
  // screen yet
  static const _arriving = 12;

  // the skeleton has been up long enough to be seen, so the rows that
  // replace it arrive; an answer quicker than the skeleton's wait just shows
  Timer? _seenTimer;
  var _seen = false;
  var _arrive = false;

  // the rows that have, so none does again as it is scrolled back to
  final _arrived = <int>{};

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
      _arrived.clear();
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
    // each built only once it is on screen
    final parts = <Widget Function()>[];
    final holding = _holding(state);
    final rows = holding ? const <QuickRow>[] : state.rows;
    final typed = state.typing ? state.rankedFor : null;
    if (!state.asking) {
      parts.add(
        () => _GroupLabel(
          'Recent',
          onClear: rows.isEmpty ? null : search.clearRecent,
        ),
      );
      if (rows.isEmpty) {
        parts.add(
          () => const _Note('Type a title to search your list and all anime.'),
        );
      }
    }
    Widget buildRow(int index) {
      final row = rows[index];
      return ArriveIn(
        key: ValueKey(row.key),
        arrive: _arrive && index < _arriving && _arrived.add(index),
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
            onPlus: () => search.addEpisode(row),
            onAdd: (status) => search.setStatus(row, status),
            onMenu: search.menuChanged,
            menuAsked: search.menuAsked,
          ),
        ),
      );
    }

    // a phone's rows are in parts, and on its side two stand across where the
    // text leaves each a name's room
    final half = (MediaQuery.sizeOf(context).width - widget.beside) / 2;
    final roomy = half >= MediaQuery.textScalerOf(context).scale(_nameRoom);
    final across = isPhoneOnSide(context) && roomy ? 2 : 1;
    void addRows(int from, int to) =>
        parts.addAll(_layAcross(from, to, across, buildRow));
    if (!state.grouped || !state.asking) {
      addRows(0, rows.length);
    } else {
      var listed = 0;
      while (listed < rows.length && isListedRow(rows[listed], state.filter)) {
        listed++;
      }
      if (listed > 0) parts.add(() => const _GroupLabel('On your list'));
      addRows(0, listed);
      if (state.listed > listedLimit && !isListOnly(state.filter)) {
        parts.add(
          () => _EndRow(
            action: 'All ${formatCount(state.listed)} on your list',
            onPressed: () => search.setFilter(
              state.filter.withPicked(FilterField.list, {onYourList}),
            ),
          ),
        );
      }
      for (var from = listed; from < rows.length;) {
        final under = rows[from].under;
        var to = from + 1;
        while (to < rows.length && rows[to].under == under) {
          to++;
        }
        parts.add(() => _GroupLabel(under ?? 'All anime'));
        addRows(from, to);
        from = to;
      }
    }
    if (state.asking) {
      // until what is asked has its answer, skeleton rows hold the list, so
      // old rows never stand in for new ones and nothing flashes
      if (holding) {
        parts.addAll(
          _layAcross(0, quickSkeletons, across, (_) => const _SkeletonRow()),
        );
      } else {
        final failed = state.failed && !isListOnly(state.filter);
        if (rows.isEmpty && !state.searching && !state.looking && !failed) {
          parts.add(() => _Note(_sayNothingFound(state)));
        }
        if (failed && !state.searching) {
          parts.add(
            () => const _Note('The online search could not be reached.'),
          );
        }
        final canRetry = failed && !state.searching;
        if (state.looking || state.canLookFurther || canRetry) {
          parts.add(
            () => _EndRow(
              text: canRetry ? null : formatSearchTally(state),
              action: state.looking
                  ? null
                  : canRetry
                  ? 'Try again'
                  : 'Look further',
              onPressed: search.lookFurther,
            ),
          );
        }
      }
    }
    // the rows share one highlight that glides to the row in focus
    return RowGlideScope(
      inset: RowGlideScope.panelInset,
      child: switch (widget.scroll) {
        null => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final part in parts) part()],
        ),
        final scroll => ListView.builder(
          controller: scroll,
          // moving through the results puts the keyboard away, which covers
          // half of them
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + Tokens.space4,
          ),
          itemCount: parts.length,
          itemBuilder: (context, index) => parts[index](),
        ),
      },
    );
  }
}

String _sayNothingFound(QuickState state) => !state.typing
    ? 'No title fits these filters.'
    : state.filter.isEmpty
    ? 'No titles match "${state.query}".'
    : 'No titles match "${state.query}" under these filters.';

/// The row under a part of a phone's results: what was gone through, and the
/// key for more, or a lamp while more is on its way.
class _EndRow extends StatelessWidget {
  const _EndRow({this.text, this.action, required this.onPressed});

  final String? text;

  /// Null while it is being done.
  final String? action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: Tokens.touchTarget),
    padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
    // the key goes under the text where they do not fit beside each other
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Tokens.space2,
      children: [
        if (text case final text?)
          Text.rich(
            TextSpan(
              children: [
                if (action == null)
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsets.only(right: Tokens.space2),
                      child: Lamp(lit: Tokens.live, pulse: true),
                    ),
                  ),
                TextSpan(text: text),
              ],
            ),
            style: AppText.caption(Tokens.inkSoft).wrapped,
          ),
        if (action case final action?)
          TextAction(label: action, onPressed: onPressed),
      ],
    ),
  );
}

// the rows [from] up to [to] under each other, or in lines of more than one
// [across]
List<Widget Function()> _layAcross(
  int from,
  int to,
  int across,
  Widget Function(int index) build,
) => [
  for (var at = from; at < to; at += across)
    across == 1
        ? () => build(at)
        : () => Row(
            children: [
              for (var beside = at; beside < at + across; beside++)
                Expanded(
                  child: beside < to ? build(beside) : const SizedBox.shrink(),
                ),
            ],
          ),
];

// the cover a row has: larger under a finger, where the row is taller
double get _coverWidth =>
    TouchTarget.active ? Tokens.listCoverWidth : Tokens.quickCoverWidth;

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

  /// A right click, or a finger that holds.
  final VoidCallback? onContextMenu;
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
          onSecondaryTap: widget.onContextMenu,
          onLongPress: widget.onContextMenu,
          child: PressWash(
            child: RowGlide(
              on: widget.focused,
              child: _RowBox(children: widget.children),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row's height and the room at its ends. Under a finger it is taller, grows
/// with the text, and its key is hit past its drawn edge, so the row's right
/// edge holds only what is left of the room.
class _RowBox extends StatelessWidget {
  const _RowBox({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => TouchTarget.active
      ? ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Tokens.listRowHeight),
          child: Padding(
            padding: const EdgeInsets.only(
              left: Tokens.space4,
              top: Tokens.space1,
              right: _touchEnd,
              bottom: Tokens.space1,
            ),
            child: Row(children: children),
          ),
        )
      : SizedBox(
          height: Tokens.quickRowHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
            child: Row(children: children),
          ),
        );

  static const _touchEnd =
      Tokens.space4 - (Tokens.touchTarget - Tokens.controlHeight) / 2;
}

class _ResultRow extends ConsumerStatefulWidget {
  const _ResultRow({
    required this.row,
    required this.typed,
    required this.focused,
    required this.onFocus,
    required this.onOpen,
    required this.onTick,
    required this.onPlus,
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

  /// One episode more, from the key a title being watched has on a phone.
  final VoidCallback onPlus;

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
  static Rect _coverOf(Rect item) {
    final height = CoverImage.heightFor(_coverWidth);
    return Rect.fromLTWH(
      item.left +
          Tokens.space4 +
          (TouchTarget.active ? 0 : Tokens.checkboxSize + Tokens.space3),
      item.top + (item.height - height) / 2,
      _coverWidth,
      height,
    );
  }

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
    final listRow = row.libraryRow ?? buildPanelRow(row, added: added);
    return LibraryRowMenu(
      row: listRow,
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
        return TouchTarget.active
            ? _touchFrame(row, listRow, handle)
            : _frame(row, handle);
      },
    );
  }

  // on a phone the row has one key, for what is done most: an episode more of
  // a title being watched, else its status. Holding the row opens the panel
  Widget _touchFrame(QuickRow row, LibraryRow listRow, PopoverHandle handle) {
    final status = row.status;
    final watching = status != null && status.isWatching;
    final count = countLibraryRow(listRow);
    return _RowFrame(
      focused: false,
      onFocus: widget.onFocus,
      onTap: widget.onOpen,
      onContextMenu: _openPanel,
      children: [
        CoverView(
          malId: row.malId,
          width: _coverWidth,
          pictureUrl: row.pictureUrl,
        ),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: RowTitles(
            name: HiddenTitles.nameFor(ref, row.malId, row.name),
            nameLines: 2,
            typed: widget.typed,
            status: watching ? status : null,
            line: watching ? '${count.done} / ${count.total}' : row.line,
            last: watching ? row.line : null,
            withScore: row.malId != null,
            malScore: row.malScore ?? row.entry?.malScore,
            yourScore: listRow.score,
          ),
        ),
        const SizedBox(width: Tokens.space2),
        SizedBox(
          width: Tokens.touchTarget,
          child: Center(
            child: watching
                ? IconSquareButton(
                    icon: AppIcons.plus,
                    label: 'One episode more',
                    onPressed: widget.onPlus,
                  )
                : StatusChip(
                    status: status,
                    onPressed: () => _openPanel(atEnd: true),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _frame(QuickRow row, PopoverHandle? handle) {
    final status = row.status;
    return _RowFrame(
      focused: widget.focused,
      onFocus: widget.onFocus,
      onTap: widget.onOpen,
      onContextMenu: handle == null ? null : _openPanel,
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
          width: StatusChip.widest(MediaQuery.textScalerOf(context)),
          child: Align(
            alignment: Alignment.centerRight,
            child: StatusChip(
              status: status,
              open: widget.focused,
              onPressed: () => _openPanel(atEnd: true),
            ),
          ),
        ),
        if (handle != null) ...[
          const SizedBox(width: Tokens.space2),
          // the panel's key shows on the highlighted row and keeps its place
          // on the others so nothing shifts
          Visibility(
            visible: widget.focused || handle.isOpen,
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

/// A row of the same shape while a search runs, so nothing pops in: on the PC
/// a faint ring where the checkbox goes, then the cover, the title and its small line
/// shaped like text, and a faint well where the status goes.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final touch = TouchTarget.active;
    return _RowBox(
      children: [
        if (!touch) ...[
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
        ],
        CoverImage(width: _coverWidth, loading: true),
        const SizedBox(width: Tokens.space3),
        const Expanded(child: SkeletonLines()),
        const SizedBox(width: Tokens.space3),
        SizedBox(
          width: touch
              ? Tokens.touchTarget
              : StatusChip.widest(MediaQuery.textScalerOf(context)),
          child: Align(
            alignment: touch ? Alignment.center : Alignment.centerRight,
            child: const Skeleton(
              width: Tokens.statusChipHeight,
              height: Tokens.statusChipHeight,
              radius: Tokens.checkboxRadius,
            ),
          ),
        ),
        // the room the three dots take on a result row
        if (!touch) const SizedBox(width: Tokens.space2 + Tokens.controlHeight),
      ],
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
