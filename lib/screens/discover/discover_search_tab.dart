import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/quick_search_bar.dart';
import '../../app/quick_search_providers.dart';
import '../../components/find_field.dart';
import '../../components/page_frame.dart';
import '../../components/smooth_scroll.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import '../library/library_filters.dart';
import '../search/search_filters.dart';
import '../search/search_results.dart';

/// Discover's Search: all anime, with every filter. With nothing asked for it
/// shows the most popular titles that are not on the list. What was asked is
/// still there when it comes up again. A phone has its search key instead.
class DiscoverSearchTab extends ConsumerStatefulWidget {
  const DiscoverSearchTab({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  @override
  ConsumerState<DiscoverSearchTab> createState() => _DiscoverSearchTabState();
}

class _DiscoverSearchTabState extends ConsumerState<DiscoverSearchTab> {
  // the pointer is over the rows, or the keyboard is in the field, whose
  // arrows move through them
  var _over = false;
  var _typing = false;

  // the same field on one line or two, so it keeps its words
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

  // the field and the keys on one line, or the keys under it with no room
  Widget _heading(
    double width,
    QuickState state,
    DiscoverSearch search, {
    required bool beside,
  }) {
    final wide = width >= _oneLine;
    final field = Focus(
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
    );
    final keys = SearchFilterKeys(
      state: state,
      search: search,
      isBeside: beside,
      onBeside: ref.read(discoverFilterOpenProvider.notifier).toggle,
      edge: wide ? 0 : PageFrame.edge,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space2),
      child: Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: wide
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.stretch,
        spacing: Tokens.space2,
        children: [
          Padding(
            key: _field,
            padding: EdgeInsets.only(
              left: PageFrame.edge,
              right: wide ? 0 : PageFrame.edge,
            ),
            child: SizedBox(
              width: wide ? Tokens.quickSearchWidth : null,
              child: field,
            ),
          ),
          if (wide) Expanded(child: keys) else keys,
        ],
      ),
    );
  }

  // the least width the field and the keys share one line at
  static const _oneLine = 760.0;
}
