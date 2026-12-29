import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/main.dart';
import 'package:konsou/shell/sync_cloud.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pump_widget.dart';
import 'render_png.dart';
import 'settings_app.dart';
import 'title_page_overrides.dart';

/// Quick search with its results standing still: [found] answers any words.
class FakeQuickSearch extends QuickSearch with StillSearch {
  FakeQuickSearch(this.recent, {this.found = const []});

  @override
  final List<QuickRow> recent;
  @override
  final List<QuickRow> found;
}

/// Discover's search, standing still in the same way.
class FakeDiscoverSearch extends DiscoverSearch with StillSearch {
  FakeDiscoverSearch({this.found = const []});

  @override
  List<QuickRow> get recent => const [];
  @override
  final List<QuickRow> found;

  @override
  QuickState build() => const QuickState(browses: true, grouped: true);

  @override
  Future<void> open() async {
    state = state.copyWith(open: true, lookedAt: 500, canLookFurther: true);
    setQuery(state.query);
  }

  @override
  void close() {}
}

/// What the stand-ins share: no list is read and nothing is asked online.
mixin StillSearch on TitleSearch {
  List<QuickRow> get recent;
  List<QuickRow> get found;

  /// The names an episode was added to.
  final added = <String>[];

  QuickState build() => const QuickState();

  @override
  Future<void> open() async => state = QuickState(
    open: true,
    recent: recent,
    grouped: TouchTarget.active,
  );

  /// Puts up the state MAL being out of reach leaves.
  void fail() => state = state.copyWith(
    online: const [],
    failed: true,
    lookedAt: 0,
    canLookFurther: false,
  );

  @override
  void setQuery(String text) => state = state.copyWith(
    query: text.trim(),
    mine: [
      for (final row in found)
        if (row.onList) row,
    ],
    online: [
      for (final row in found)
        if (!row.onList) row,
    ],
  );

  @override
  void setFilter(LibraryFilter filter, {Duration wait = Duration.zero}) =>
      _ask(filter, state.order);

  @override
  void setOrder(SearchOrder order) => _ask(state.filter, order);

  @override
  void clearFilters() => _ask(const LibraryFilter(), SearchOrder.top);

  void _ask(LibraryFilter filter, SearchOrder order) {
    state = state.copyWith(
      filter: filter,
      order: order,
      lookedAt: 500,
      canLookFurther: !state.typing,
    );
    setQuery(state.query);
  }

  /// How often Look further was pressed.
  var looks = 0;

  @override
  void lookFurther() => looks++;

  // there is no list to read again
  @override
  void menuChanged(bool open, VoidCallback close) {}

  @override
  Future<void> addEpisode(QuickRow row) async => added.add(row.name);

  @override
  void close() => state = const QuickState();
}

/// Discover's For you with its shelves standing still.
class FakeForYou extends ForYou {
  FakeForYou(this.shown);

  final ForYouState shown;

  /// How often the page asked for them.
  var opened = 0;

  @override
  ForYouState build() => shown;

  @override
  Future<void> open() async => opened++;
}

/// One of MAL's lists for Discover, answered from [lists] by its source.
class FakeMalList extends MalList {
  FakeMalList(this.lists);

  final Map<SearchSource, MalListState> lists;

  @override
  MalListState build(SearchSource source) =>
      lists[source] ?? const MalListState(rows: [], asking: false);

  @override
  Future<void> refresh() async {}
}

/// Discover's plus, which only notes what was added.
class FakeFoundTitles extends FoundTitles {
  final added = <(int, EntryStatus)>[];

  @override
  Future<void> add(QuickRow row, EntryStatus status) async =>
      added.add((row.malId!, status));
}

/// A pumped phone app: its router, what to take a picture of, its providers.
typedef PhoneApp = ({
  GoRouter router,
  GlobalKey shot,
  ProviderContainer container,
});

/// The whole app on a phone's screen of [size] with system [bars] at its
/// edges, over [rows], which are read again when the provider is. Title 7 has a
/// page, unless [titlePages] answers for others. [account] is a sync to use
/// instead of one standing still at [sync], and [news] what it brings. [more] goes over the rest. Without
/// [touch] it is the PC's window instead.
Future<PhoneApp> pumpPhoneApp(
  WidgetTester tester, {
  required Size size,
  EdgeInsets bars = EdgeInsets.zero,
  List<LibraryRow> rows = const [],
  List<QuickRow> recent = const [],
  List<QuickRow> found = const [],
  SyncAccountState? sync,
  FakeSyncAccount Function(List<String> calls)? account,
  int titles = 1284,
  Map<String, Object> saved = const {},
  double textScale = 1,
  bool touch = true,
  List<Override>? titlePages,
  ForYouState forYou = const ForYouState(asking: false),
  Map<SearchSource, MalListState> lists = const {},
  Stream<Set<String>> news = const Stream.empty(),
  List<Override> more = const [],
}) async {
  await loadAppFonts();
  TouchTarget.debugForce = touch;
  addTearDown(() => TouchTarget.debugForce = null);
  SharedPreferences.setMockInitialValues(saved);
  mockWindowBounds(size);
  setWindow(tester, size);
  tester.view.padding = FakeViewPadding(
    left: bars.left,
    top: bars.top,
    right: bars.right,
    bottom: bars.bottom,
  );
  tester.view.viewPadding = tester.view.padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final router = buildRouter(
    cloud: SyncCloud(cue: SyncCue.synced, label: 'Synced', onPressed: () {}),
  );
  addTearDown(router.dispose);
  final shot = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: shot,
      child: ProviderScope(
        overrides: [
          ...buildSettingsOverrides(
            calls: [],
            sync: sync,
            account: account,
            files: noFiles,
            copies: const [],
            covers: 155189248,
            titles: titles,
            canSave: false,
            streamer: false,
            update: null,
          ),
          libraryRowsProvider.overrideWith((ref) async => [...rows]),
          coverStoreProvider.overrideWithValue(null),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
          syncedNewsProvider.overrideWith((ref) => news),
          syncCloudStateProvider.overrideWithValue(SyncCue.synced),
          quickSearchProvider.overrideWith(
            () => FakeQuickSearch(recent, found: found),
          ),
          discoverSearchProvider.overrideWith(
            () => FakeDiscoverSearch(found: found),
          ),
          forYouProvider.overrideWith(() => FakeForYou(forYou)),
          malListProvider.overrideWith2((source) => FakeMalList(lists)),
          foundTitlesProvider.overrideWith(FakeFoundTitles.new),
          ...titlePages ?? buildTitlePageOverrides(),
          ...more,
        ],
        child: KonsouApp(router: router),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  return (
    router: router,
    shot: shot,
    container: ProviderScope.containerOf(
      tester.element(find.byType(KonsouApp)),
    ),
  );
}
