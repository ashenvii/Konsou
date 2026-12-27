import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/touch_target.dart';

part 'discover_tab.g.dart';

/// The tabs of Discover, in their order.
enum DiscoverTab {
  forYou('For you'),
  season('This season'),
  top('Top 10'),
  search('Search');

  const DiscoverTab(this.label);

  final String label;

  /// Those this device has: a phone's search is behind its search key.
  static List<DiscoverTab> get shown => [
    for (final tab in values)
      if (tab != search || !TouchTarget.active) tab,
  ];
}

/// The tab Discover is on, kept while another page is up.
@Riverpod(keepAlive: true)
class DiscoverTabChoice extends _$DiscoverTabChoice {
  @override
  DiscoverTab build() => DiscoverTab.forYou;

  void pick(DiscoverTab tab) => state = tab;
}
