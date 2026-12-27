import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/main.dart';
import 'package:konsou/shell/sync_cloud.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pump_widget.dart';
import 'render_png.dart';
import 'settings_app.dart';
import 'title_page_overrides.dart';

/// Quick search with its results standing still.
class FakeQuickSearch extends QuickSearch {
  FakeQuickSearch(this.recent);

  final List<QuickRow> recent;

  @override
  QuickState build() => const QuickState();

  @override
  Future<void> open() async => state = QuickState(open: true, recent: recent);

  @override
  void setQuery(String text) => state = state.copyWith(query: text.trim());

  @override
  void close() => state = const QuickState();
}

/// A pumped phone app: its router, what to take a picture of, its providers.
typedef PhoneApp = ({
  GoRouter router,
  GlobalKey shot,
  ProviderContainer container,
});

/// The whole app on a phone's screen of [size] with system [bars] at its
/// edges, over [rows]. Title 7 has a page, unless [titlePages] answers for
/// others. [account] is a sync to use
/// instead of one standing still at [sync]. [more] goes over the rest. Without
/// [touch] it is the PC's window instead.
Future<PhoneApp> pumpPhoneApp(
  WidgetTester tester, {
  required Size size,
  EdgeInsets bars = EdgeInsets.zero,
  List<LibraryRow> rows = const [],
  List<QuickRow> recent = const [],
  SyncAccountState? sync,
  FakeSyncAccount Function(List<String> calls)? account,
  int titles = 1284,
  Map<String, Object> saved = const {},
  double textScale = 1,
  bool touch = true,
  List<Override>? titlePages,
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
          libraryRowsProvider.overrideWith((ref) async => rows),
          coverStoreProvider.overrideWithValue(null),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
          syncCloudStateProvider.overrideWithValue(SyncCue.synced),
          quickSearchProvider.overrideWith(() => FakeQuickSearch(recent)),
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
