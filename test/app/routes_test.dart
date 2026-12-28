import 'package:flutter/widgets.dart' show Scrollable, Text;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/app/open_settings.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/sync_cloud_key.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/update_providers.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/screens/settings/settings_heading.dart';
import 'package:konsou/screens/settings/settings_list.dart';
import 'package:konsou/screens/settings/sync_row.dart';
import 'package:konsou/screens/settings/version_row.dart';
import 'package:konsou/main.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsou/design/timings.dart';

import '../support/library_rows.dart';
import '../support/phone_app.dart';
import '../support/render_png.dart' show loadAppFonts;
import '../support/settings_app.dart';
import '../support/title_page_overrides.dart';

void main() {
  setUpAll(loadAppFonts);

  // the page's own heading; the rail names each page too, in a smaller size
  Finder pageTitle(String label) => find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        widget.data == label &&
        // the Library's name sits at label size, in the keys' soft ink
        (widget.style?.fontSize == Tokens.text3 ||
            widget.style?.color == Tokens.inkSoft),
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  // the rail item itself, not the page title that shares its name
  Finder railItem(String label) => find.descendant(
    of: find.byType(AppRail),
    matching: find.bySemanticsLabel(label),
  );

  LibraryRow row(String entryId, {int? malId}) =>
      buildRow(entryId, name: 'Saved name', addedAt: 1, malId: malId);

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final router = buildRouter(cloud: const SyncCloudKey());
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRowsProvider.overrideWith((ref) async => <LibraryRow>[]),
          ...buildTitlePageOverrides(),
          discoverSearchProvider.overrideWith(FakeDiscoverSearch.new),
          forYouProvider.overrideWith(
            () => FakeForYou(const ForYouState(asking: false)),
          ),
          coverStoreProvider.overrideWithValue(null),
          syncAccountProvider.overrideWith(() => FakeSyncAccount(null, [])),
          appUpdateProvider.overrideWith(() => FakeAppUpdate(null, [])),
          titleCountProvider.overrideWith((ref) => Stream.value(1)),
          titleNamesProvider.overrideWith(FakeTitleNames.new),
          localCopiesProvider.overrideWith((ref) async => []),
          appVersionProvider.overrideWith((ref) async => '1.0.0'),
          canSaveFilesProvider.overrideWithValue(true),
          for (final key in [autoMarkEarlierKey, streamerModeKey])
            switchSettingProvider(key).overrideWith(FakeSwitch.new),
          notLinkedPageProvider('a').overrideWith(
            (ref) async => const NotLinkedPage(
              entry: TitleEntry(
                entryId: 'a',
                status: EntryStatus.watching,
                episodesWatched: 0,
                finishedWatches: [],
                name: 'Scott Pilgrim Takes Off',
              ),
              suggestions: [],
            ),
          ),
        ],
        child: KonsouApp(router: router),
      ),
    );
    // the shell ignores window events for a moment after it opens
    await tester.pump(Timings.windowRestoreSettle);
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('opens on the Library', (tester) async {
    await pumpApp(tester);
    expect(pageTitle('Library'), findsOneWidget);
  });

  testWidgets('each rail item opens its own page', (tester) async {
    await pumpApp(tester);
    for (final destination in [...railDestinations, settingsDestination]) {
      await tester.tap(railItem(destination.label));
      await tester.pumpAndSettle();
      // the page title, not the rail's spoken label
      expect(
        destination == settingsDestination
            ? find.byType(SettingsHeading)
            : pageTitle(destination.label),
        findsOneWidget,
      );
    }
  });

  testWidgets('Ctrl+comma opens Settings', (tester) async {
    await pumpApp(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsHeading), findsOneWidget);
  });

  testWidgets('the cloud opens Settings at Sync, also from further down it', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byType(SyncCloudKey));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsHeading), findsOneWidget);

    final sync = find.byType(SyncRow);
    final top = tester.getTopLeft(sync);
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(sync),
        scrollDelta: const Offset(0, 500),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sync).dy, lessThan(top.dy));
    await tester.tap(find.byType(SyncCloudKey));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sync), top);
  });

  testWidgets('Settings opens at the part asked for, also from inside it', (
    tester,
  ) async {
    await pumpApp(tester);
    final list = find.byType(SettingsList);
    bool isActive(String part) {
      final settings = tester.widget<SettingsList>(list);
      return settings.items[settings.active!].label == part;
    }

    openSettings(tester.element(find.byType(LibraryScreen)), aboutPartLabel);
    await tester.pumpAndSettle();
    expect(isActive(aboutPartLabel), isTrue);
    final foot = tester.getRect(find.byType(VersionRow));
    expect(foot.bottom, lessThan(800));

    openSettings(tester.element(list), dataPartLabel);
    await tester.pumpAndSettle();
    expect(isActive(dataPartLabel), isTrue);
    final data = tester.getRect(find.byType(VersionRow)).top;
    expect(data, greaterThan(foot.top));

    // scrolled away from it, and asked for once more
    final scroll = Scrollable.of(
      tester.element(find.byType(VersionRow)),
    ).position..jumpTo(0);
    await tester.pumpAndSettle();
    expect(isActive(dataPartLabel), isFalse);
    openSettings(tester.element(list), dataPartLabel);
    await tester.pumpAndSettle();
    expect(isActive(dataPartLabel), isTrue);
    expect(scroll.pixels, greaterThan(0));
  });

  testWidgets('the rail stays while the page changes', (tester) async {
    await pumpApp(tester);
    await tester.tap(railItem('Watching'));
    await tester.pumpAndSettle();
    expect(find.byType(AppRail), findsOneWidget);
  });

  test('a row opens its title, or its own page while it is not linked', () {
    expect(buildDetailPath(row('a', malId: 7)), '/title/7?entry=a');
    expect(buildDetailPath(row('a')), '/entry/a');
    expect(buildTitlePath(7), '/title/7');
  });

  testWidgets('a title opens on its own page, inside the shell', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();

    // in the top and in the jump bar
    expect(find.text('Sousou no Frieren'), findsWidgets);
    expect(find.byType(AppRail), findsOneWidget);
  });

  testWidgets('a not-linked entry opens on its own page', (tester) async {
    final router = await pumpApp(tester);
    router.push(buildEntryPath('a'));
    await tester.pumpAndSettle();

    expect(find.text('Scott Pilgrim Takes Off'), findsOneWidget);
  });

  testWidgets('Ctrl+1 to 3 open the pages of the rail from anywhere', (
    tester,
  ) async {
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    final router = await pumpApp(tester);
    String place() => router.state.uri.toString();
    await press(LogicalKeyboardKey.digit2);
    expect(place(), watchingPath);
    await press(LogicalKeyboardKey.digit3);
    expect(place(), discoverPath);
    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.digit1);
    expect(place(), libraryPath);
    await press(LogicalKeyboardKey.numpad2);
    expect(place(), watchingPath);

    // the page waits under an open review
    final host =
        ProviderScope.containerOf(tester.element(find.byType(AppRail)))
            .read(toastHostProvider.notifier)
          ..show(
            ToastMessage(
              'Completed',
              review: const ReviewOffer(entryId: 'z', titles: []),
            ),
          )
          ..setReviewOpen(true);
    await tester.pump(Timings.windowRestoreSettle);
    await press(LogicalKeyboardKey.digit1);
    expect(place(), watchingPath);
    host.dismiss();
    await tester.pumpAndSettle();
  });

  testWidgets('Alt+Left goes back, and does nothing with nowhere to go', (
    tester,
  ) async {
    Future<void> altLeft() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
    }

    final router = await pumpApp(tester);
    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();
    await altLeft();
    expect(find.text('Sousou no Frieren'), findsNothing);
    expect(pageTitle('Library'), findsOneWidget);

    await altLeft();
    expect(pageTitle('Library'), findsOneWidget);
  });

  testWidgets('the mouse back button goes back', (tester) async {
    final router = await pumpApp(tester);
    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kBackMouseButton,
    );
    await mouse.down(tester.getCenter(find.text('Sousou no Frieren').first));
    await mouse.up();
    await tester.pumpAndSettle();

    expect(find.text('Sousou no Frieren'), findsNothing);
    expect(pageTitle('Library'), findsOneWidget);
  });

  testWidgets('Alt+Right opens the pages Back left, until another is '
      'opened', (tester) async {
    Future<void> press(LogicalKeyboardKey arrow) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(arrow);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
    }

    final router = await pumpApp(tester);
    String place() => router.state.uri.toString();
    // nothing to go forward to yet
    await press(LogicalKeyboardKey.arrowRight);
    expect(place(), libraryPath);

    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();
    router.push(buildEntryPath('a'));
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowLeft);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(place(), libraryPath);
    await press(LogicalKeyboardKey.arrowRight);
    expect(place(), '/title/7');
    await press(LogicalKeyboardKey.arrowRight);
    expect(place(), '/entry/a');
    // Back still works from a page Forward opened
    await press(LogicalKeyboardKey.arrowLeft);
    expect(place(), '/title/7');

    await tester.tap(railItem(settingsDestination.label));
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.arrowRight);
    expect(place(), settingsPath);

    // Back from Settings has no page behind it and goes to the Library
    await press(LogicalKeyboardKey.arrowLeft);
    expect(place(), libraryPath);
    await press(LogicalKeyboardKey.arrowRight);
    expect(place(), settingsPath);
  });

  testWidgets('the mouse forward button goes forward', (tester) async {
    final router = await pumpApp(tester);
    router.push(buildTitlePath(7));
    await tester.pumpAndSettle();
    for (final button in [kBackMouseButton, kForwardMouseButton]) {
      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: button,
      );
      await mouse.down(tester.getCenter(find.byType(AppRail)));
      await mouse.up();
      await tester.pumpAndSettle();
    }
    expect(router.state.uri.toString(), '/title/7');
  });

  test('the services provider must be overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(() => container.read(servicesProvider), throwsA(anything));
  });
}
