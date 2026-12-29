import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/cap_centered_text.dart';
import '../components/page_dim.dart';
import '../components/back_guard.dart';
import '../components/phone_window.dart';
import '../components/find_field.dart';
import 'shown_entries.dart';
import '../components/touch_target.dart';
import '../components/floating_panel.dart' show dropShadow;
import '../components/layer_fade.dart';
import '../components/presence.dart';
import '../components/key_cap.dart';
import '../components/smooth_scroll.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/entry_status.dart';
import '../library/quick_search.dart';
import '../screens/library/library_filters.dart';
import '../screens/search/search_filters.dart';
import '../screens/search/search_results.dart';
import '../shell/phone_opened_page.dart';
import '../shell/quick_search_field.dart';
import '../shell/title_bar_room.dart';
import 'quick_search_providers.dart';

/// Quick search's results: the page dimmed and the panel hung from the
/// search field in the bar, which is where the words are typed. It opens from
/// the field or Ctrl K. On a phone it is a page with a field of its own.
class QuickSearchLayer extends ConsumerStatefulWidget {
  const QuickSearchLayer({super.key, this.onOpen, this.onMore});

  /// A row was opened: go to its Detail page.
  final ValueChanged<QuickRow>? onOpen;

  /// Goes on with the words typed in Discover, from the PC's panel.
  final ValueChanged<String>? onMore;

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
            child: _Open(
              state: _shown,
              search: search,
              scroll: _scroll,
              onMore: widget.onMore,
            ),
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
      // words handed over as it opened
      initial: state.query,
      hint: 'Your list and all anime',
      width: double.infinity,
      closeWhenEmpty: false,
      onChanged: search.setQuery,
      onClose: search.close,
    );
    final onSide = isPhoneOnSide(context);
    final filters = SearchFilterKeys(
      state: state,
      search: search,
      isBeside: _beside,
      onBeside: () => setState(() => _beside = !_beside),
      edge: onSide ? 0 : Tokens.space4,
    );
    return FadeTransition(
      opacity: Presence.heldOf(context)!,
      alwaysIncludeSemantics: true,
      child: BackGuard(
        on: open,
        onBack: search.close,
        child: BlockSemantics(
          child: PhoneOpenedPage(
            onBack: search.close,
            title: onSide ? SearchLine(field: field, keys: filters) : field,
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
                        child: SearchResults(
                          insideRegion: QuickSearchField,
                          state: state,
                          search: search,
                          scroll: scroll,
                          beside: _beside ? Tokens.filterPanelWidth : 0,
                        ),
                      ),
                      SearchSideFilters(
                        search: search,
                        open: _beside,
                        onClose: _closeBeside,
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
}

/// The dim and the panel, arriving on the [Presence] spring above them.
class _Open extends StatelessWidget {
  const _Open({
    required this.state,
    required this.search,
    required this.scroll,
    required this.onMore,
  });

  final QuickState state;
  final QuickSearch search;
  final SmoothScrollController scroll;
  final ValueChanged<String>? onMore;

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
                width: TitleBarRoom.of(context, box.maxWidth).panel.width,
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
                      decoration: BoxDecoration(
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
                              // the panel is as tall as its rows, up to the
                              // window
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: SingleChildScrollView(
                                    controller: scroll,
                                    // the scrollbar lies in the margin beside
                                    // the highlight, clear of what the rows
                                    // hold
                                    child: SearchResults(
                                      insideRegion: QuickSearchField,
                                      state: state,
                                      search: search,
                                      onMore: switch (onMore) {
                                        final more? => () {
                                          search.close();
                                          more(state.query);
                                        },
                                        null => null,
                                      },
                                    ),
                                  ),
                                ),
                                _Footer(
                                  row:
                                      !isHoldingRows(state) &&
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
