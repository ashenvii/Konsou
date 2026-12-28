import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_tab.dart';
import '../../components/cap_centered.dart';
import '../../components/heading_ground.dart';
import '../../components/heading_row.dart';
import '../../components/page_frame.dart';
import '../../components/page_title.dart';
import '../../components/tab_row.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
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

  static IconDef _iconFor(DiscoverTab tab) => switch (tab) {
    DiscoverTab.forYou => AppIcons.heart,
    DiscoverTab.season => AppIcons.schedule,
    DiscoverTab.top => AppIcons.rank,
    DiscoverTab.search => AppIcons.search,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = DiscoverTab.shown;
    final choice = ref.watch(discoverTabChoiceProvider);
    final tab = tabs.contains(choice) ? choice : tabs.first;
    final shared = HeadingGround.maybeOf(context);
    TabRow names({EdgeInsets padding = EdgeInsets.zero}) => TabRow(
      padding: padding,
      tabs: [
        for (final tab in tabs)
          (
            label: tab.label,
            icon: TouchTarget.active ? _iconFor(tab) : null,
            count: null,
          ),
      ],
      shown: tabs.indexOf(tab),
      onPick: (index) =>
          ref.read(discoverTabChoiceProvider.notifier).pick(tabs[index]),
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
              child: ColoredBox(color: Tokens.railFill, child: names()),
            )
          else
            LayoutBuilder(
              builder: (context, room) => Padding(
                padding: const EdgeInsets.symmetric(vertical: Tokens.space2),
                child: Row(
                  children: [
                    // a phone's bar says the page's name
                    if (!TouchTarget.active && room.maxWidth >= _nameRoom)
                      const Padding(
                        padding: EdgeInsets.only(left: PageFrame.edge),
                        child: _Name(),
                      ),
                    // out to both edges of the page
                    Expanded(
                      child: names(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PageFrame.edge,
                        ),
                      ),
                    ),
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
