import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/screens/discover/found_card.dart';
import 'package:konsou/screens/discover/season_tab.dart';
import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/discover_tab.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/open_settings.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/sync_account.dart' show StopReason;
import 'package:konsou/app/system_back.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/components/heading_switcher.dart';
import 'package:konsou/components/icon_face.dart';
import 'package:konsou/components/picture_overlay.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/components/toast_view.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/screens/settings/other_device_row.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/components/page_title.dart';
import 'package:konsou/components/panel_frame.dart';
import 'package:konsou/screens/settings/settings_part_list.dart';
import 'package:konsou/screens/settings/settings_screen.dart';
import 'package:konsou/icons/app_icons.dart';
import 'package:konsou/shell/nekomimi_logo.dart';
import 'package:konsou/shell/phone_nav.dart';
import 'package:konsou/shell/search_key.dart';
import 'package:konsou/shell/side_menu.dart';

import '../support/library_screen_app.dart';
import '../support/discover_rows.dart';
import '../support/phone_app.dart';
import '../support/pump_widget.dart' show pumpWidget;

class _FakeActions implements EntryActions {
  final calls = <String>[];

  @override
  Future<void> finishEdits() async => calls.add('edits');

  @override
  Future<void> finishRemovals() async => calls.add('removals');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServices extends Fake implements Services {
  _FakeServices(this.calls);

  final List<String> calls;

  @override
  CoverStore? get coverStore => null;

  @override
  Future<void> syncBeforeLeaving() async => calls.add('sync');

  @override
  Future<void> comeBack() async => calls.add('back');
}

void main() {
  const upright = Size(360, 780);
  const onSide = Size(780, 360);
  const bars = EdgeInsets.only(top: 24, bottom: 16);

  late bool left;
  setUp(() => left = false);

  Future<PhoneApp> pump(
    WidgetTester tester, {
    Size size = upright,
    int count = 0,
    double textScale = 1,
    Map<String, Object> saved = const {'library.layout': 'list'},
    Map<SearchSource, MalListState> lists = const {},
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      rows: [
        for (var i = 0; i < count; i++) listedRow('$i', 'watching', addedAt: i),
      ],
      saved: saved,
      lists: lists,
      textScale: textScale,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') left = true;
        return null;
      },
    );
    return app;
  }

  // Android's Back key
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('Back closes the menu, then leaves the app', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await tester.pumpAndSettle();
    expect(find.byType(SideMenu), findsOneWidget);
    await back(tester);
    expect(find.byType(SideMenu), findsNothing);
    expect(left, isFalse);
    await back(tester);
    expect(left, isTrue);
  });

  for (final (way, size) in [('upright', upright), ('on its side', onSide)]) {
    testWidgets('the menu leaves the key that opened it, $way', (tester) async {
      await pump(tester, size: size);
      final key = find.byWidgetPredicate(
        (part) => part is IconFace && part.icon == AppIcons.menu,
      );
      final at = tester.getCenter(key);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(find.byType(NekomimiLogo), findsOneWidget);
      expect(tester.getCenter(key), at);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(find.byType(SideMenu), findsNothing);
    });

    testWidgets('a finger pushes the menu shut, $way', (tester) async {
      await pump(tester, size: size);
      await tester.tap(find.bySemanticsLabel('Menu'));
      await tester.pumpAndSettle();
      final row = find.text('Settings').first;
      final open = tester.getTopLeft(row);

      // not far enough, and it comes back
      var finger = await tester.startGesture(tester.getCenter(row));
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-50, 0));
      await tester.pump();
      expect(tester.getTopLeft(row).dx, closeTo(open.dx - 50, 31));
      final held = tester.getTopLeft(row).dx;
      await finger.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(tester.getTopLeft(row).dx, closeTo(held + 20, 0.5));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row), open);

      finger = await tester.startGesture(tester.getCenter(row));
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-200, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(SideMenu), findsNothing);
      expect(find.byType(LibraryScreen), findsOneWidget);
    });
  }

  testWidgets('the menu says how many titles there are and how sync stands', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('1,284'), findsOneWidget);
    expect(find.text('Not signed in'), findsOneWidget);
  });

  testWidgets('Back from what the menu opened returns to the menu', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(PhoneNav), findsNothing);
    await back(tester);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.byType(SideMenu), findsOneWidget);
    await back(tester);
    expect(find.byType(SideMenu), findsNothing);
    expect(left, isFalse);
  });

  group('Settings', () {
    // the part's name in the heading, or the page's
    Finder heading(String name) =>
        find.descendant(of: find.byType(PageTitle), matching: find.text(name));

    Future<PhoneApp> openFront(
      WidgetTester tester, {
      Size size = upright,
      double textScale = 1,
    }) async {
      final app = await pump(tester, size: size, textScale: textScale);
      openSettings(tester.element(find.byType(LibraryScreen)));
      await tester.pumpAndSettle();
      return app;
    }

    const parts = {
      'Sync': 'Your library is only on this device',
      'Library': 'Streamer mode',
      'Your data': 'Delete library',
      'Controls': 'Search button',
      'About': 'Privacy policy',
    };

    testWidgets('each part opens over the front and Back closes it', (
      tester,
    ) async {
      await openFront(tester);
      for (final MapEntry(key: name, value: setting) in parts.entries) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(heading(name), findsOneWidget);
        expect(find.text(setting), findsOneWidget);
        await back(tester);
        expect(heading('Settings'), findsOneWidget);
        expect(find.text(setting), findsNothing);
      }
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(heading('Settings'), findsOneWidget);
      await back(tester);
      expect(find.byType(LibraryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Back to the front leaves the keyboard down', (tester) async {
      await openFront(tester);
      await tester.tap(find.byType(EditableText));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();
      await back(tester);
      expect(heading('Settings'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('a search asked for on a part leaves the front alone', (
      tester,
    ) async {
      await openFront(tester);
      await tester.tap(find.text('Sync'));
      await tester.pumpAndSettle();
      ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)))
          .read(settingsFindRequestProvider.notifier)
          .open();
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(heading('Sync'), findsOneWidget);
    });

    testWidgets('the front is where it was left', (tester) async {
      await openFront(tester, size: const Size(568, 320));
      double top() => tester.getTopLeft(find.text('About')).dy;
      await tester.ensureVisible(find.text('About'));
      await tester.pumpAndSettle();
      final left = top();
      expect(find.text('Sync').hitTestable(), findsNothing);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      await back(tester);
      expect(top(), left);
    });

    testWidgets('a part from the menu goes back to the menu', (tester) async {
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('Menu'));
      await tester.pumpAndSettle();
      for (final (item, part) in [
        ('Import and export', 'Your data'),
        ('Google Drive', 'Sync'),
        ("About and what's new", 'About'),
      ]) {
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
        expect(heading(part), findsOneWidget);
        await back(tester);
        expect(find.byType(SettingsScreen), findsNothing);
        expect(find.byType(SideMenu), findsOneWidget);
      }
    });

    testWidgets('a part asked for from another takes its place', (
      tester,
    ) async {
      await openFront(tester);
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      for (final _ in [1, 2]) {
        openSettings(tester.element(find.byType(SettingsScreen)), 'Sync');
        await tester.pumpAndSettle();
        expect(heading('Sync'), findsOneWidget);
      }
      await back(tester);
      expect(heading('Settings'), findsOneWidget);
      await back(tester);
      expect(find.byType(LibraryScreen), findsOneWidget);
    });

    testWidgets("a toast's key opens the part it is about", (tester) async {
      final app = await pump(tester);
      app.container
          .read(toastHostProvider.notifier)
          .show(
            ToastMessage.of(
              formatSyncStopped(StopReason.signInAgain),
              settingsPart: 'Sync',
            ),
          );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(openSettingsLabel));
      await tester.pumpAndSettle();
      expect(heading('Sync'), findsOneWidget);
      await back(tester);
      expect(find.byType(LibraryScreen), findsOneWidget);
    });

    testWidgets('a part there is none of shows the front', (tester) async {
      final app = await pump(tester);
      unawaited(app.router.push('/settings?part=Nothing'));
      await tester.pumpAndSettle();
      expect(heading('Settings'), findsOneWidget);
      expect(find.byType(SettingsPartList), findsOneWidget);
    });

    testWidgets('turning the phone keeps the part, and what is typed', (
      tester,
    ) async {
      await openFront(tester);
      await tester.tap(find.text('Your data'));
      await tester.pumpAndSettle();
      tester.view.physicalSize = onSide;
      await tester.pumpAndSettle();
      expect(heading('Your data'), findsOneWidget);
      expect(find.text('Import a list'), findsOneWidget);
      await back(tester);
      expect(heading('Settings'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'nsfw');
      await tester.pumpAndSettle();
      tester.view.physicalSize = upright;
      await tester.pumpAndSettle();
      expect(find.text('nsfw'), findsOneWidget);
      expect(find.text('Streamer mode'), findsOneWidget);
    });

    testWidgets('a part in the place of another starts at its top', (
      tester,
    ) async {
      final app = await pump(tester, size: const Size(568, 320));
      unawaited(app.router.push('/settings?part=Library'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Streamer mode'));
      await tester.pumpAndSettle();
      expect(find.text('Title names').hitTestable(), findsNothing);
      openSettings(tester.element(find.byType(SettingsScreen)), 'About');
      await tester.pumpAndSettle();
      expect(find.text('Version').hitTestable(), findsOneWidget);
    });

    testWidgets('large text fits the front and every part', (tester) async {
      for (final size in [upright, onSide, const Size(568, 320)]) {
        final app = await openFront(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull, reason: '$size');
        for (final name in parts.keys) {
          unawaited(app.router.push('/settings?part=$name'));
          await tester.pumpAndSettle();
          expect(heading(name), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$name at $size');
          await back(tester);
        }
        await tester.enterText(find.byType(EditableText), 'copy');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'search at $size');
      }
    });
  });

  testWidgets('Back closes a sheet, the search and Find before the page', (
    tester,
  ) async {
    final app = await pump(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort')));
    await tester.pumpAndSettle();
    expect(find.byType(PanelFrame), findsOneWidget);
    // it reaches the foot of the screen, over the bar
    expect(
      tester.getRect(find.byType(PanelFrame)).bottom,
      greaterThan(tester.getRect(find.byType(PhoneNav)).top),
    );
    await back(tester);
    expect(find.byType(PanelFrame), findsNothing);

    await app.container.read(quickSearchProvider.notifier).open();
    await tester.pumpAndSettle();
    expect(app.container.read(quickSearchProvider).open, isTrue);
    expect(find.text('Your list and all anime'), findsOneWidget);
    await back(tester);
    expect(app.container.read(quickSearchProvider).open, isFalse);

    app.container.read(libraryFindChoiceProvider.notifier).open();
    await tester.pumpAndSettle();
    await back(tester);
    expect(app.container.read(libraryFindChoiceProvider), isNull);
    expect(left, isFalse);
  });

  testWidgets('a Back while the search leaves goes to the page', (
    tester,
  ) async {
    final app = await pump(tester);
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SearchKey));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Your list and all anime'), findsOneWidget);
    await back(tester);
    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(find.byType(PhoneNav), findsOneWidget);
  });

  testWidgets('the search starts empty each time', (tester) async {
    final app = await pump(tester);
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SearchKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'frieren');
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.byType(SearchKey), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('frieren'), findsNothing);
  });

  testWidgets('turning the phone closes the filters beside the page', (
    tester,
  ) async {
    final app = await pump(tester, size: onSide, count: 3);
    await tester.tap(find.bySemanticsLabel('Filter'));
    await tester.pumpAndSettle();
    expect(app.container.read(libraryFilterOpenProvider), isTrue);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = upright;
    await tester.pumpAndSettle();
    expect(app.container.read(libraryFilterOpenProvider), isFalse);
  });

  testWidgets('a small phone on its side has the rail, with keys of a full '
      'size', (tester) async {
    for (final size in const [Size(568, 320), Size(640, 360)]) {
      await pump(tester, size: size, count: 3);
      expect(tester.getRect(find.byType(PhoneNav)).right, lessThan(100));
      final key = tester.getRect(find.byType(LibraryFilterKey));
      expect(key.height, greaterThanOrEqualTo(47.9), reason: '$size');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a menu too tall for a phone on its side keeps clear of the bars '
      'and scrolls to its foot', (tester) async {
    const small = Size(568, 320);
    final room = bars.deflateRect(Offset.zero & small);
    void expectInRoom(Rect panel) {
      expect(panel.top, greaterThanOrEqualTo(room.top));
      expect(panel.bottom, lessThanOrEqualTo(room.bottom));
    }

    await pump(tester, size: small, count: 3);
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort')));
    await tester.pumpAndSettle();
    expectInRoom(tester.getRect(find.byType(PanelFrame)));
    await tester.drag(find.byType(PanelFrame), const Offset(0, -200));
    await tester.pumpAndSettle();
    expectInRoom(tester.getRect(find.text('Oldest first')));
    await back(tester);

    await tester.tap(find.byType(HeadingSwitcher));
    await tester.pumpAndSettle();
    final menu = find.byType(AppMenu);
    expectInRoom(tester.getRect(menu));
    await tester.drag(menu, const Offset(0, -200));
    await tester.pumpAndSettle();
    expectInRoom(
      tester.getRect(find.descendant(of: menu, matching: find.text('Dropped'))),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text fits the frame and the menu', (tester) async {
    for (final size in [upright, onSide, const Size(320, 568)]) {
      await pump(tester, size: size, textScale: 2);
      await tester.tap(find.bySemanticsLabel('Menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$size');
      await back(tester);
    }
  });

  testWidgets('large text is never cut in the menu', (tester) async {
    await pump(tester, textScale: 2);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await tester.pumpAndSettle();
    final words = find.descendant(
      of: find.byType(SideMenu),
      matching: find.byType(RichText),
    );
    expect(words, findsAtLeast(4));
    for (final text in tester.renderObjectList<RenderParagraph>(words)) {
      expect(text.didExceedMaxLines, isFalse, reason: text.text.toPlainText());
    }
  });

  testWidgets('Back closes a large picture first', (tester) async {
    var closed = 0;
    await pumpWidget(
      tester,
      PictureOverlay(
        onClose: () => closed++,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
    expect(BackGuard.takeBack(), isTrue);
    expect(closed, 1);
  });

  testWidgets('what still waits is saved as the app leaves the screen', (
    tester,
  ) async {
    final actions = _FakeActions();
    await pumpWidget(
      tester,
      ProviderScope(
        overrides: [
          entryActionsProvider.overrideWithValue(actions),
          servicesProvider.overrideWithValue(_FakeServices(actions.calls)),
        ],
        child: Router.withConfig(
          config: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const SystemBack(child: SizedBox.shrink()),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final state in [
      AppLifecycleState.resumed,
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(actions.calls, ['back', 'edits', 'removals', 'sync']);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(actions.calls.last, 'back');
  });

  testWidgets('Back from Discover goes to the Library', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('Discover'));
    await tester.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsNothing);
    await back(tester);
    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(left, isFalse);
  });

  testWidgets('a title has no bar', (tester) async {
    final app = await pump(tester);
    unawaited(app.router.push('/title/7'));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneNav), findsNothing);
    await back(tester);
    expect(find.byType(PhoneNav), findsOneWidget);
  });

  testWidgets('turning the phone keeps the page', (tester) async {
    await pump(tester, count: 3);
    final page = tester.state(find.byType(LibraryScreen));
    tester.view.physicalSize = onSide;
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(LibraryScreen)), same(page));
    // the rail is beside it now
    expect(tester.getRect(find.byType(PhoneNav)).right, lessThan(100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the search key sits on the side picked in Settings', (
    tester,
  ) async {
    final app = await pump(tester);
    app.router.go(discoverPath);
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byType(SearchKey)).dx, greaterThan(180));
    unawaited(app.router.push('/settings?part=Controls'));
    await tester.pumpAndSettle();
    // greyed: a phone has no such keys
    expect(find.byType(OtherDeviceRow), findsOneWidget);
    await tester.tap(find.text('Left'));
    await tester.pumpAndSettle();
    await back(tester);
    expect(tester.getCenter(find.byType(SearchKey)).dx, lessThan(180));
  });

  for (final size in [upright, onSide]) {
    testWidgets('a toast covers neither the key nor the bar at $size', (
      tester,
    ) async {
      final app = await pump(tester, size: size);
      app.router.go(discoverPath);
      await tester.pumpAndSettle();
      app.container
          .read(toastHostProvider.notifier)
          .show(ToastMessage('Marked as Completed'));
      await tester.pump(const Duration(milliseconds: 400));
      final toast = tester.getRect(find.byType(ToastView));
      for (final type in [SearchKey, PhoneNav]) {
        expect(toast.overlaps(tester.getRect(find.byType(type))), isFalse);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('a toast keeps its place from page to page', (tester) async {
    final app = await pump(tester);
    app.container
        .read(toastHostProvider.notifier)
        .show(ToastMessage('Signed out', undo: () async {}));
    await tester.pump(const Duration(milliseconds: 400));
    final place = tester.getRect(find.byType(ToastView));
    unawaited(app.router.push('/settings'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(find.byType(ToastView)), place);
    }
    app.router.pop();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getRect(find.byType(ToastView)), place);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a toast on a phone has a close key and is swiped away', (
    tester,
  ) async {
    final app = await pump(tester);
    final host = app.container.read(toastHostProvider.notifier);
    for (final (way, goes) in [
      (const Offset(0, 60), true),
      (const Offset(70, 0), true),
      (const Offset(0, 20), false),
    ]) {
      host.show(ToastMessage('Removed', undo: () async {}));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      await tester.timedDrag(
        find.byType(ToastView),
        way,
        const Duration(milliseconds: 400),
      );
      await tester.pump();
      expect(
        app.container.read(toastHostProvider).shown == null,
        goes,
        reason: '$way',
      );
    }
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    expect(app.container.read(toastHostProvider).shown, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the open menu hides the page from a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.semantics.byLabel('Discover'), findsOne);
    await tester.tap(find.bySemanticsLabel('Menu'));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Discover'), findsNothing);
    expect(find.semantics.byLabel(RegExp('^Google Drive')), findsOne);
    handle.dispose();
  });

  group('the search key', () {
    Future<PhoneApp> open(WidgetTester tester, {Size size = upright}) async {
      final app = await pump(tester, size: size, lists: buildDiscoverLists());
      app.container
          .read(discoverTabChoiceProvider.notifier)
          .pick(DiscoverTab.season);
      app.router.go(discoverPath);
      await tester.pumpAndSettle();
      return app;
    }

    // what shows of it on the page, whose edge cuts it off
    double seen(WidgetTester tester) {
      final key = find.byType(SearchKey);
      final cut = tester.getRect(
        find.ancestor(of: key, matching: find.byType(ClipRect)).first,
      );
      expect(cut.bottom, lessThanOrEqualTo(tester.view.physicalSize.height));
      expect(cut.overlaps(tester.getRect(find.byType(PhoneNav))), isFalse);
      return cut.bottom - tester.getRect(key).top;
    }

    Future<void> scroll(WidgetTester tester, double by) async {
      await tester.drag(find.byType(SeasonTab), Offset(0, by));
      await tester.pumpAndSettle();
    }

    testWidgets('is on Discover alone', (tester) async {
      final app = await pump(tester, count: 3);
      expect(find.byType(SearchKey), findsNothing);
      app.router.go(discoverPath);
      await tester.pumpAndSettle();
      expect(find.byType(SearchKey), findsOneWidget);
      unawaited(app.router.push('/title/7'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchKey).hitTestable(), findsNothing);
    });

    for (final size in [upright, onSide]) {
      testWidgets('is all gone as the page is scrolled down, and back as it '
          'is scrolled up, at $size', (tester) async {
        await open(tester, size: size);
        expect(seen(tester), greaterThan(Tokens.searchKeySize));
        await scroll(tester, -300);
        expect(seen(tester), lessThanOrEqualTo(-Tokens.peekHeight));
        await scroll(tester, 100);
        expect(seen(tester), greaterThan(Tokens.searchKeySize));
      });
    }

    testWidgets('does not come back for a finger that rolls', (tester) async {
      await open(tester);
      final finger = await tester.startGesture(const Offset(180, 500));
      for (final by in [-60.0, -60.0, -60.0, 4.0, 5.0]) {
        await finger.moveBy(Offset(0, by));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expect(seen(tester), lessThan(0));
    });

    testWidgets('is back at the end, clear of the last row', (tester) async {
      await open(tester);
      for (var i = 0; i < 12; i++) {
        await scroll(tester, -400);
      }
      final last = find.byType(FoundCard).last;
      expect(seen(tester), greaterThan(Tokens.searchKeySize));
      expect(
        tester.getRect(last).bottom,
        lessThan(tester.getRect(find.byType(SearchKey)).top),
      );
    });

    testWidgets('is back when another tab is picked', (tester) async {
      final app = await open(tester);
      await scroll(tester, -300);
      expect(seen(tester), lessThan(0));
      app.container
          .read(discoverTabChoiceProvider.notifier)
          .pick(DiscoverTab.top);
      await tester.pumpAndSettle();
      expect(seen(tester), greaterThan(Tokens.searchKeySize));
    });

    testWidgets('stays for a screen reader', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester);
      await scroll(tester, -300);
      expect(seen(tester), greaterThan(Tokens.searchKeySize));
    });
  });
}
