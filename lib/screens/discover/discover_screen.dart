import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_tab.dart';
import '../../components/cap_centered.dart';
import '../../components/heading_ground.dart';
import '../../components/heading_row.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/page_title.dart';
import '../../components/tab_key.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import 'discover_search_tab.dart';
import 'for_you_tab.dart';
import 'season_tab.dart';
import 'top_tab.dart';

/// Discover: anime to find, in tabs. For you goes by the list, This season and
/// Top 10 by MAL, and Search has all anime with every filter. On a phone the
/// search is behind the search key. Only the tab that shows asks MAL.
class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  // the least width the page's name has beside its tabs
  static const _nameRoom = 640.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = DiscoverTab.shown;
    final choice = ref.watch(discoverTabChoiceProvider);
    final tab = tabs.contains(choice) ? choice : tabs.first;
    final shared = HeadingGround.maybeOf(context);
    final names = _Names(
      tabs: tabs,
      shown: tab,
      onPick: ref.read(discoverTabChoiceProvider.notifier).pick,
    );
    return ColoredBox(
      color: Tokens.ground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shared != null)
            HeadingRow(
              shared: shared,
              end: PageFrame.edge,
              // the names let what is behind them through, and falling leaves
              // behind their words cannot be read past
              child: ColoredBox(color: Tokens.railFill, child: names),
            )
          else
            LayoutBuilder(
              builder: (context, room) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PageFrame.edge,
                  vertical: Tokens.space2,
                ),
                child: Row(
                  children: [
                    // a phone's bar says the page's name
                    if (!TouchTarget.active && room.maxWidth >= _nameRoom)
                      const Padding(
                        padding: EdgeInsets.only(right: Tokens.space4),
                        child: _Name(),
                      ),
                    Expanded(child: names),
                  ],
                ),
              ),
            ),
          Expanded(
            child: switch (tab) {
              DiscoverTab.forYou => ForYouTab(onOpen: onOpen),
              DiscoverTab.season => SeasonTab(onOpen: onOpen),
              DiscoverTab.top => TopTab(onOpen: onOpen),
              DiscoverTab.search => DiscoverSearchTab(onOpen: onOpen),
            },
          ),
        ],
      ),
    );
  }
}

// the page's name, its capitals level with the names beside it
class _Name extends StatelessWidget {
  const _Name();

  @override
  Widget build(BuildContext context) =>
      CapCentered(style: AppText.heading, child: const PageTitle('Discover'));
}

// the tabs' names in a row, to swipe where they do not fit, with the one that
// shows brought into view
class _Names extends StatefulWidget {
  const _Names({required this.tabs, required this.shown, required this.onPick});

  final List<DiscoverTab> tabs;
  final DiscoverTab shown;
  final ValueChanged<DiscoverTab> onPick;

  @override
  State<_Names> createState() => _NamesState();
}

class _NamesState extends State<_Names> {
  final _shown = GlobalKey();

  @override
  void initState() {
    super.initState();
    _bringIn(slides: false);
  }

  @override
  void didUpdateWidget(_Names old) {
    super.didUpdateWidget(old);
    if (old.shown != widget.shown) _bringIn();
  }

  void _bringIn({bool slides = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final name = _shown.currentContext;
        if (name == null) return;
        Scrollable.ensureVisible(
          name,
          alignment: 0.5,
          duration: slides
              ? chooseMotionDuration(name, Tokens.motionSlide)
              : Duration.zero,
          curve: Curves.easeOut,
        );
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      spacing: Tokens.space1,
      children: [
        for (final tab in widget.tabs)
          KeyedSubtree(
            key: tab == widget.shown ? _shown : ValueKey(tab),
            child: TabKey(
              label: tab.label,
              selected: tab == widget.shown,
              onPressed: () => widget.onPick(tab),
            ),
          ),
      ],
    ),
  );
}
