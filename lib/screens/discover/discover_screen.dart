import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/quick_search_bar.dart';
import '../../app/quick_search_providers.dart';
import '../../components/find_field.dart';
import '../../components/heading_ground.dart';
import '../../components/heading_row.dart';
import '../../components/page_frame.dart';
import '../../components/page_title.dart';
import '../../components/phone_window.dart';
import '../../components/smooth_scroll.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import '../library/library_filters.dart';
import '../search/search_filters.dart';
import '../search/search_results.dart';

/// Discover: all anime as a page, with every filter. With nothing asked for it
/// shows the most popular titles that are not on the list. What was asked is
/// still there when it comes up again. Words are typed in its field, on a
/// phone behind the search key.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  // the pointer is over the rows, or the keyboard is in the field, whose
  // arrows move through them
  var _over = false;
  var _typing = false;

  // it stands elsewhere on a phone's side, and keeps its words there
  final _field = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(discoverSearchProvider.notifier).open();
    });
  }

  // in a narrow window they are a sheet
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (hasFilterSheet(context) && ref.read(discoverFilterOpenProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _closeBeside();
      });
    }
  }

  void _closeBeside() => ref.read(discoverFilterOpenProvider.notifier).close();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(discoverSearchProvider);
    final search = ref.read(discoverSearchProvider.notifier)
      ..onOpenRow = widget.onOpen;
    final beside =
        ref.watch(discoverFilterOpenProvider) && !hasFilterSheet(context);
    return ColoredBox(
      color: Tokens.ground,
      child: LayoutBuilder(
        builder: (context, room) {
          final rest = room.maxWidth - Tokens.filterPanelWidth;
          // on the smallest screens the filters lie over the page: beside
          // them nothing on it could be read
          final width = beside && rest >= Tokens.filterPageMinWidth
              ? rest
              : room.maxWidth;
          return Stack(
            children: [
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _heading(width, state, search, beside: beside),
                    Expanded(
                      child: MouseRegion(
                        opaque: false,
                        onEnter: (_) => setState(() => _over = true),
                        onExit: (_) => setState(() => _over = false),
                        child: SmoothScroll(
                          // other rows start at their top
                          restart: (state.query, state.filter, state.order),
                          builder: (context, scroll) => SearchResults(
                            state: state,
                            search: search,
                            scroll: scroll,
                            beside: MediaQuery.sizeOf(context).width - width,
                            lit: _over || _typing,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SearchSideFilters(
                search: search,
                open: beside,
                onClose: _closeBeside,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _heading(
    double width,
    QuickState state,
    DiscoverSearch search, {
    required bool beside,
  }) {
    final shared = HeadingGround.maybeOf(context);
    final wide = width >= _oneLine;
    final field = KeyedSubtree(
      key: _field,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (typing) => setState(() => _typing = typing),
        onKeyEvent: (node, event) => handleSearchKey(search, event),
        child: FindField(
          // words handed over from Quick search take the place of its own
          key: ValueKey(search.handed),
          initial: state.query,
          hint: 'Search all anime',
          width: double.infinity,
          closeWhenEmpty: false,
          autofocus: false,
          onChanged: search.setQuery,
          onClose: () => FocusManager.instance.primaryFocus?.unfocus(),
        ),
      ),
    );
    final keys = SearchFilterKeys(
      state: state,
      search: search,
      isBeside: beside,
      onBeside: ref.read(discoverFilterOpenProvider.notifier).toggle,
      edge: shared != null || wide ? 0 : PageFrame.edge,
    );
    if (shared != null) {
      return HeadingRow(
        shared: shared,
        end: PageFrame.edge,
        // the keys let what is behind them through, and falling leaves
        // behind their words cannot be read past
        child: ColoredBox(color: Tokens.railFill, child: keys),
      );
    }
    // a phone's bar says the page's name, and its search key is the field
    if (isPhone(context)) {
      return Padding(
        padding: const EdgeInsets.only(
          top: Tokens.space2,
          bottom: Tokens.space1,
        ),
        child: keys,
      );
    }
    const title = Padding(
      padding: EdgeInsets.only(right: Tokens.space4),
      child: PageTitle('Discover'),
    );
    if (wide) {
      return Padding(
        padding: PageFrame.top,
        child: Row(
          children: [
            title,
            SizedBox(width: Tokens.quickSearchWidth, child: field),
            const SizedBox(width: Tokens.space2),
            Expanded(child: keys),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: Tokens.space2, bottom: Tokens.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Tokens.space2 - TouchTarget.overhang,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
            child: Row(
              children: [
                title,
                Expanded(child: field),
              ],
            ),
          ),
          keys,
        ],
      ),
    );
  }

  // the least width the name, the field and the keys share one line at
  static const _oneLine = 840.0;
}
