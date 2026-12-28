import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/components/heading_switcher.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/settings/settings_parts.dart';
import 'package:konsou/screens/settings/shortcuts_row.dart';
import 'package:konsou/shell/nekomimi_logo.dart';

import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders the phone's frame round the app: heading, bar or rail, search key,
/// side menu, search page, Settings with two of its parts and a title. Does nothing in
/// `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  // with the clock's line and the strip for swipes; on its side the camera
  // is at the left
  const sizes = {
    'up': (Size(360, 780), EdgeInsets.only(top: 24, bottom: 16)),
    'up412': (Size(412, 915), EdgeInsets.only(top: 40, bottom: 24)),
    'side': (Size(780, 360), EdgeInsets.only(left: 24, top: 24, bottom: 16)),
    'small': (Size(568, 320), EdgeInsets.only(top: 24)),
    'side640': (Size(640, 360), EdgeInsets.only(left: 24, bottom: 16)),
    // the menu alone
    'narrow': (Size(320, 568), EdgeInsets.only(top: 24)),
    'keys': (Size(915, 412), EdgeInsets.only(left: 40, top: 28, right: 48)),
  };

  const recent = [
    QuickRow(
      entryId: 'a',
      malId: 1,
      name:
          'Kusuriya no Hitorigoto: The Apothecary Diaries, the second season '
          'with a very long name',
      line: 'TV, 2025',
      status: EntryStatus.completed,
    ),
    QuickRow(malId: 2, name: 'Sousou no Frieren', line: 'TV, 2023'),
    QuickRow(
      entryId: 'c',
      malId: 3,
      name: 'Dungeon Meshi',
      line: 'TV, 2024',
      status: EntryStatus.onHold,
    ),
  ];

  for (final MapEntry(key: way, value: (size, bars)) in sizes.entries) {
    void shot(
      String name,
      Future<void> Function(WidgetTester tester, PhoneApp app) act, {
      Map<String, Object> saved = const {'library.layout': 'grid'},
      double textScale = 1,
    }) => testWidgets('render $name $way', (tester) async {
      final app = await pumpPhoneApp(
        tester,
        size: size,
        bars: bars,
        rows: sampleRows,
        recent: recent,
        saved: saved,
        textScale: textScale,
        sync: (
          status: SyncStatus(
            SyncPhase.synced,
            lastSyncedAt: DateTime(2025, 12, 20, 21, 14),
          ),
          signingIn: false,
        ),
      );
      await act(tester, app);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      await capturePng(tester, app.shot, '$folder/frame_${name}_$way.png');
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: folder == null || (way == 'narrow' && !name.contains('menu')));

    shot('library', (tester, app) async {});
    shot(
      'left',
      (tester, app) async {},
      saved: const {'library.layout': 'list', 'phone.searchSide': 'left'},
    );
    shot('discover', (tester, app) async {
      app.router.go('/discover');
    });
    // the smallest has no room for him on its side
    if (way != 'small') {
      shot('logo', (tester, app) async {
        await tester.tap(find.byType(NekomimiLogo));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await capturePng(tester, app.shot, '$folder/frame_logo_felt_$way.png');
        await tester.pump(const Duration(milliseconds: 400));
        await capturePng(tester, app.shot, '$folder/frame_logo_name_$way.png');
      });
    }
    shot('menu', (tester, app) => tester.tap(find.bySemanticsLabel('Menu')));
    shot('menu_moves', (tester, app) async {
      final shoot = frameShooter(tester, app.shot, '$folder/menu_$way');
      await tester.tap(find.bySemanticsLabel('Menu'));
      await tester.pump();
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        await shoot();
      }
      await tester.pump(const Duration(seconds: 1));
      final finger = await tester.startGesture(
        tester.getCenter(find.text('Settings')),
      );
      for (var i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(-40, 0));
        await tester.pump(const Duration(milliseconds: 16));
        await shoot();
      }
    });
    shot('search', (tester, app) async {
      await app.container.read(quickSearchProvider.notifier).open();
    });
    shot('settings', (tester, app) async {
      // done only once the page is left, so not waited for
      unawaited(app.router.push('/settings'));
    });
    for (final (name, part) in [
      ('settings_sync', syncPartLabel),
      ('settings_data', dataPartLabel),
    ]) {
      shot(name, (tester, app) async {
        // done only once the page is left, so not waited for
        unawaited(
          app.router.push(
            Uri(path: '/settings', queryParameters: {'part': part}).toString(),
          ),
        );
      });
    }
    shot('settings_find', (tester, app) async {
      // done only once the page is left, so not waited for
      unawaited(app.router.push('/settings'));
      await tester.pump();
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'copy');
    });
    shot('controls', (tester, app) async {
      // done only once the page is left, so not waited for
      unawaited(app.router.push('/settings?part=Controls'));
    });
    shot('controls_said', (tester, app) async {
      unawaited(app.router.push('/settings?part=Controls'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text(ShortcutsRow.text.name), warnIfMissed: false);
    });
    void say(PhoneApp app, ToastMessage message) =>
        app.container.read(toastHostProvider.notifier).show(message);
    const long = (
      name:
          'Kusuriya no Hitorigoto: The Apothecary Diaries, the second season '
          'with a very long name',
      malId: null,
    );
    shot('toast_left', (tester, app) async {
      say(app, ToastMessage('Removed', undo: () async {}, subject: long));
    }, saved: const {'phone.searchSide': 'left'});
    shot('toast_stars', (tester, app) async {
      say(
        app,
        ToastMessage(
          'Completed',
          undo: () async {},
          subject: long,
          rateEntryId: 'a',
          rating: 8,
        ),
      );
    });
    shot('toast_settings', (tester, app) async {
      unawaited(app.router.push('/settings'));
      await tester.pump(const Duration(seconds: 1));
      say(app, ToastMessage.of(googleAwayToast));
    });
    shot('refused', (tester, app) async {
      await tester.longPress(find.byType(LibraryGridCard).first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      say(
        app,
        ToastMessage('Set it to Watching first', kind: ToastKind.refusal),
      );
    });
    shot('title', (tester, app) async {
      // done only once the page is left, so not waited for
      unawaited(app.router.push('/title/7'));
    });
    shot(
      'sort',
      (tester, app) => tester.tap(find.bySemanticsLabel(RegExp('^Sort'))),
    );
    shot('status', (tester, app) => tester.tap(find.byType(HeadingSwitcher)));
    shot('filters', (tester, app) async {
      app.container.read(libraryFilterOpenProvider.notifier).toggle();
    });
    shot('find', (tester, app) async {
      app.container.read(libraryFindChoiceProvider.notifier).open();
    });
    shot('letters', (tester, app) async {
      app.container
          .read(librarySortChoiceProvider.notifier)
          .pickSort(SortBy.name);
    });
    shot('large', (tester, app) async {}, textScale: 2);
    shot(
      'largemenu',
      (tester, app) => tester.tap(find.bySemanticsLabel('Menu')),
      textScale: 2,
    );
    shot('toast', (tester, app) async {
      app.container
          .read(toastHostProvider.notifier)
          .show(
            ToastMessage(
              'Marked as Completed',
              subject: (name: 'Sousou no Frieren', malId: 1),
              rateEntryId: 'a',
              undo: () async {},
            ),
          );
    });
  }
}
