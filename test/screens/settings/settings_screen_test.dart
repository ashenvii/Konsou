import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/app_switch.dart';
import 'package:konsou/components/choice_key.dart';
import 'package:konsou/components/confirm_sheet.dart';
import 'package:konsou/components/key_cap.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/settings/backup_row.dart';
import 'package:konsou/screens/settings/export_row.dart';
import 'package:konsou/screens/settings/settings_list.dart';
import 'package:konsou/screens/settings/settings_part_list.dart';
import 'package:konsou/screens/settings/settings_press_row.dart';
import 'package:konsou/screens/settings/settings_switch_row.dart';
import 'package:konsou/screens/settings/settings_screen.dart';
import 'package:konsou/screens/settings/settings_section.dart';
import 'package:konsou/sync/sync_record.dart';

import '../../support/render_png.dart' show loadAppFonts;
import '../../support/settings_app.dart';

const _pc = Size(1232, 756);
const _phone = Size(390, 844);

SyncAccountState _at(
  SyncPhase phase, {
  StopReason? reason,
  bool signingIn = false,
}) => (status: SyncStatus(phase, stopReason: reason), signingIn: signingIn);

ListFilesState _chosen({required int added}) => (
  job: null,
  chosen: (
    fileName: 'list.xml',
    file: (record: SyncRecord(), names: const {}, unread: 0),
    counts: (added: added, kept: 24, unread: 0),
  ),
  saved: null,
);

void main() {
  setUpAll(loadAppFonts);

  // the page's clock stops with it
  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  int? active(WidgetTester tester) =>
      tester.widget<SettingsList>(find.byType(SettingsList)).active;

  Finder inList(String label) => find.descendant(
    of: find.byType(SettingsList),
    matching: find.text(label),
  );

  LocalCopy copyOf(CopyChanges? since) => (
    file: File('none'),
    savedAt: DateTime(2025, 3, 4),
    isExtra: false,
    before: null,
    titles: 12,
    since: since,
  );
  final copies = [copyOf((added: 1, removed: 0, watched: 24, changed: 0))];

  testWidgets('the list goes to a part and stays put itself', (tester) async {
    await pumpSettings(tester, size: _pc, lessMotion: true);
    final before = tester.getTopLeft(find.byType(SettingsList));
    await tester.tap(inList('Your data'));
    await tester.pump();
    await tester.pump();
    expect(active(tester), 3);
    expect(tester.getTopLeft(find.byType(SettingsList)), before);
    expect(tester.getTopLeft(find.text('Your data').last).dy, lessThan(80));
    await close(tester);
  });

  testWidgets('the part picked last stays marked at the end of the page', (
    tester,
  ) async {
    await pumpSettings(tester, size: _pc, lessMotion: true);
    await tester.tap(inList('Controls'));
    await tester.pump();
    await tester.pump();
    expect(active(tester), 4);
    await close(tester);
  });

  testWidgets('the list follows the scroll', (tester) async {
    await pumpSettings(tester, size: _pc);
    expect(active(tester), 0);
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    scroll.jumpTo(150);
    await tester.pump();
    await tester.pump();
    expect(active(tester), 1);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(active(tester), 5);
    await close(tester);
  });

  testWidgets('a narrow window has no list and no shortcuts', (tester) async {
    await pumpSettings(tester, size: _phone);
    expect(find.byType(SettingsList), findsNothing);
    expect(find.text('Keyboard shortcuts'), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a switch is not drawn before it is read', (tester) async {
    await pumpSettings(tester, size: _pc, streamer: null);
    final row = find.widgetWithText(SettingsSwitchRow, 'Streamer mode');
    expect(row, findsOneWidget);
    final drawn = find.descendant(of: row, matching: find.byType(AppSwitch));
    expect(drawn, findsNothing);

    final streamer = switchSettingProvider(streamerModeKey);
    final container = ProviderScope.containerOf(tester.element(row));
    await container.read(streamer.notifier).set(on: true);
    await tester.pump();
    // there from its first frame, not on its way over
    final knob = find.descendant(of: drawn, matching: find.byType(Transform));
    final place = tester.getTopLeft(knob);
    await tester.pump(Tokens.motionSlide);
    expect(tester.getTopLeft(knob), place);
    await close(tester);
  });

  testWidgets('a switch is pressed anywhere on its row and says its state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpSettings(tester, size: _pc);
    final row = find.bySemanticsLabel(RegExp('^Streamer mode'));
    expect(
      tester.getSemantics(row),
      isSemantics(hasToggledState: true, isToggled: false),
    );
    await tester.tap(find.text('Streamer mode'));
    await tester.pump();
    expect(
      tester.getSemantics(row),
      isSemantics(hasToggledState: true, isToggled: true),
    );
    await close(tester);
    handle.dispose();
  });

  for (final (state, words, key, asks) in [
    (
      _at(SyncPhase.off),
      'Keep your library on all your devices',
      'Sign in with Google',
      'sign in',
    ),
    (_at(SyncPhase.synced), 'Synced', 'Sync now', 'sync'),
    (_at(SyncPhase.waiting), 'Waiting for a connection', 'Try now', 'sync'),
    (
      _at(SyncPhase.stopped, reason: StopReason.signInAgain),
      'Sync has stopped',
      'Sign in again',
      'sign in',
    ),
    (
      _at(SyncPhase.stopped, reason: StopReason.driveFull),
      'Sync has stopped',
      'Try now',
      'sync',
    ),
  ]) {
    testWidgets('sync says "$words" and offers "$key"', (tester) async {
      final page = await pumpSettings(tester, size: _pc, sync: state);
      expect(find.text(words), findsOneWidget);
      // the shortcuts name one of them too
      await tester.tap(find.widgetWithText(AppButton, key));
      expect(page.calls, [asks]);
      final signedIn = state.status.phase != SyncPhase.off;
      expect(find.text('Sign out'), signedIn ? findsOneWidget : findsNothing);
      await close(tester);
    });
  }

  testWidgets('a build with no sign-in says so and offers nothing', (
    tester,
  ) async {
    await pumpSettings(tester, size: _pc);
    expect(find.textContaining('no Google sign-in'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsNothing);
    await close(tester);
  });

  testWidgets('an open sign-in can be started again', (tester) async {
    final page = await pumpSettings(
      tester,
      size: _pc,
      sync: _at(SyncPhase.off, signingIn: true),
    );
    expect(find.textContaining("Finish on Google's page"), findsOneWidget);
    await tester.tap(find.text('Sign in with Google'));
    expect(page.calls, ['sign in']);
    await close(tester);
  });

  testWidgets('a chosen list shows its counts and waits for Add', (
    tester,
  ) async {
    final page = await pumpSettings(
      tester,
      size: const Size(1232, 2400),
      files: _chosen(added: 1180),
    );
    expect(find.text('1,180'), findsOneWidget);
    // nothing went wrong, so nothing is said of it
    expect(find.text('Could not be read'), findsNothing);
    expect(page.calls, isEmpty);
    await tester.tap(find.text('Add 1,180 titles'));
    expect(page.calls, ['add']);
    await close(tester);
  });

  testWidgets('a list with nothing new has nothing to add', (tester) async {
    await pumpSettings(
      tester,
      size: const Size(1232, 2400),
      files: _chosen(added: 0),
    );
    expect(find.textContaining(RegExp(r'^Add \d')), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    await close(tester);
  });

  testWidgets('without a save window saving is greyed out', (tester) async {
    await pumpSettings(tester, size: _pc, canSave: false);
    expect(find.byType(ExportRow), findsNothing);
    expect(find.byType(BackupRow), findsNothing);
    expect(find.text(ExportRow.text.name), findsOneWidget);
    expect(find.text(BackupRow.text.name), findsOneWidget);
    // its own key, greyed; a tap says why
    final export = find.text(ExportRow.action);
    double seen() => tester
        .widget<FadeTransition>(
          find
              .ancestor(of: export, matching: find.byType(FadeTransition))
              .first,
        )
        .opacity
        .value;
    expect(seen(), Tokens.offAlpha);
    await tester.tap(export, warnIfMissed: false);
    await tester.pump();
    expect(seen(), 0);
    expect(find.text('Desktop only').hitTestable(), findsWidgets);
    await tester.pump(Tokens.toastMessageTime);
    await tester.pump();
    expect(seen(), Tokens.offAlpha);
    expect(find.text('Import file...'), findsOneWidget);
    await close(tester);
  });

  testWidgets('without kept covers there is no row for them', (tester) async {
    await pumpSettings(tester, size: _pc, covers: null);
    expect(find.text('Downloaded covers'), findsNothing);
    await close(tester);
  });

  testWidgets('no copy yet says so and has nothing to show', (tester) async {
    await pumpSettings(tester, size: _pc);
    expect(find.textContaining('None saved yet.'), findsOneWidget);
    expect(find.text('Show'), findsNothing);
    await close(tester);
  });

  testWidgets('an earlier version says what changed since', (tester) async {
    await pumpSettings(tester, size: _pc, copies: copies, lessMotion: true);
    await tester.ensureVisible(find.text('Show'));
    await tester.pump();
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(
      find.text('Since then: 1 title added, 24 episodes watched'),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('a version nothing can be compared with says nothing about '
      'changes', (tester) async {
    await pumpSettings(
      tester,
      size: const Size(1232, 2400),
      copies: [copyOf(null)],
      lessMotion: true,
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.text('12 titles'), findsOneWidget);
    expect(find.textContaining('since'), findsNothing);
    await close(tester);
  });

  group('restoring an earlier version', () {
    Future<List<String>> ask(
      WidgetTester tester, {
      SyncAccountState? sync,
    }) async {
      final page = await pumpSettings(
        tester,
        size: const Size(1232, 2400),
        copies: copies,
        sync: sync,
        lessMotion: true,
      );
      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.tap(find.text('Restore'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Restore the version from 4 March 2025?'),
        findsOneWidget,
      );
      expect(page.calls, isEmpty);
      return page.calls;
    }

    testWidgets('goes on only after the yes', (tester) async {
      final calls = await ask(tester);
      expect(find.textContaining('other devices follow'), findsNothing);
      await tester.tap(find.widgetWithText(AppButton, 'Restore').last);
      await tester.pumpAndSettle();
      expect(calls, ['go back to 12']);
      expect(find.byType(ConfirmSheet), findsNothing);
      await close(tester);
    });

    testWidgets('says what the other devices do when signed in', (
      tester,
    ) async {
      await ask(tester, sync: _at(SyncPhase.synced));
      expect(find.textContaining('other devices follow'), findsOneWidget);
      await close(tester);
    });

    for (final (how, leave) in <(String, Future<void> Function(WidgetTester))>[
      ('Cancel', (tester) => tester.tap(find.text('Cancel'))),
      ('Escape', (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape)),
      ('a click beside it', (tester) => tester.tapAt(const Offset(20, 20))),
    ]) {
      testWidgets('$how changes nothing', (tester) async {
        final calls = await ask(tester);
        await leave(tester);
        await tester.pumpAndSettle();
        expect(find.byType(ConfirmSheet), findsNothing);
        expect(calls, isEmpty);
        await close(tester);
      });
    }
  });

  group('the search', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.pump();
      await tester.pump();
    }

    for (final (size, name) in [(_pc, 'a window'), (_phone, 'a phone')]) {
      testWidgets('leaves only what it finds, on $name', (tester) async {
        await pumpSettings(tester, size: size);
        await type(tester, 'nsfw');
        expect(find.text('Streamer mode'), findsOneWidget);
        expect(find.byType(SettingsSection), findsOneWidget);
        expect(find.text('Title names'), findsNothing);
        await close(tester);
      });
    }

    testWidgets('leaves only the shortcuts it finds', (tester) async {
      await pumpSettings(tester, size: const Size(1232, 2400));
      final all = tester.widgetList(find.byType(KeyCaps)).length;
      await type(tester, 'undo');
      expect(find.byType(KeyCaps), findsOneWidget);
      expect(find.text('Anywhere'), findsOneWidget);
      expect(find.text('Library tabs'), findsNothing);
      await type(tester, 'hotkeys');
      expect(find.byType(KeyCaps), findsNWidgets(all));
      await close(tester);
    });

    testWidgets('takes the keyboard when asked, and keeps what is typed', (
      tester,
    ) async {
      await pumpSettings(tester, size: _pc);
      await type(tester, 'nsfw');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)))
          .read(settingsFindRequestProvider.notifier)
          .open();
      await tester.pump();
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
      expect(field.controller.text, 'nsfw');
      await close(tester);
    });

    testWidgets('says when nothing matches, and Clear brings all back', (
      tester,
    ) async {
      await pumpSettings(tester, size: _pc);
      await type(tester, 'zzz');
      expect(find.text('No setting matches "zzz".'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.byType(SettingsSection), findsNWidgets(6));
      await close(tester);
    });

    testWidgets('a part picked in the list ends it and goes there', (
      tester,
    ) async {
      await pumpSettings(tester, size: _pc, lessMotion: true);
      await type(tester, 'nsfw');
      expect(active(tester), isNull);
      await tester.tap(inList('Your data'));
      await tester.pump();
      await tester.pump();
      expect(find.text('nsfw'), findsNothing);
      expect(active(tester), 3);
      expect(tester.getTopLeft(find.text('Your data').last).dy, lessThan(80));
      await close(tester);
    });
  });

  testWidgets('title names has one of three on', (tester) async {
    await pumpSettings(tester, size: _pc);
    bool on(String label) =>
        tester.widget<ChoiceKey>(find.widgetWithText(ChoiceKey, label)).on;
    expect(on('Romaji'), isTrue);
    await tester.tap(find.text('English'));
    await tester.pump();
    expect((on('Romaji'), on('English'), on('Japanese')), (false, true, false));
    await close(tester);
  });

  group('deleting the library', () {
    Future<List<String>> ask(WidgetTester tester, SyncPhase phase) async {
      final page = await pumpSettings(
        tester,
        size: const Size(1232, 2400),
        sync: _at(phase),
        lessMotion: true,
      );
      await tester.tap(find.widgetWithText(AppButton, 'Delete library...'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Delete your library?'), findsOneWidget);
      expect(find.textContaining('1,241 titles'), findsOneWidget);
      expect(page.calls, isEmpty);
      return page.calls;
    }

    final confirm = find.widgetWithText(AppButton, 'Delete library');

    testWidgets('signed in, it leaves Drive alone unless asked', (
      tester,
    ) async {
      final calls = await ask(tester, SyncPhase.synced);
      expect(find.textContaining('keep theirs'), findsOneWidget);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(calls, ['delete here']);
      await close(tester);
    });

    testWidgets('the check takes Drive too, and is off the next time', (
      tester,
    ) async {
      final calls = await ask(tester, SyncPhase.synced);
      await tester.tap(find.text('Delete from Google Drive too'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('delete theirs'), findsOneWidget);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(calls, ['delete everywhere']);
      await tester.tap(find.widgetWithText(AppButton, 'Delete library...'));
      await tester.pumpAndSettle();
      expect(find.textContaining('keep theirs'), findsOneWidget);
      await close(tester);
    });

    testWidgets('signed out, it says nothing of Drive', (tester) async {
      final calls = await ask(tester, SyncPhase.off);
      expect(find.text('Delete from Google Drive too'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await close(tester);
    });

    testWidgets('an empty library has nothing to delete', (tester) async {
      await pumpSettings(tester, size: _pc, titles: 0);
      final key = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Delete library...'),
      );
      expect(key.onPressed, isNull);
      await close(tester);
    });
  });

  testWidgets('keys do nothing while a file is worked on', (tester) async {
    await pumpSettings(
      tester,
      size: _pc,
      files: (job: ListJob.exporting, chosen: null, saved: null),
    );
    final key = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Import file...'),
    );
    expect(key.onPressed, isNull);
    await close(tester);
  });

  group('on a phone', () {
    const names = [
      'Sync',
      'Appearance',
      'Library',
      'Your data',
      'Controls',
      'About',
    ];

    for (final size in const [Size(360, 780), Size(780, 360)]) {
      testWidgets('the front has the parts and none of their settings, at '
          '$size', (tester) async {
        await pumpSettings(
          tester,
          size: size,
          touch: true,
          sync: _at(SyncPhase.waiting),
        );
        expect(find.byType(SettingsSection), findsNothing);
        expect(find.text('Streamer mode'), findsNothing);
        expect(find.text('Waiting for a connection'), findsOneWidget);
        for (final name in names) {
          final row = find.widgetWithText(SettingsPressRow, name);
          expect(tester.getSize(row).height, greaterThanOrEqualTo(60));
        }
        await close(tester);
      });
    }

    testWidgets('a part has the page to itself', (tester) async {
      await pumpSettings(
        tester,
        size: const Size(360, 780),
        touch: true,
        startAt: 'Library',
      );
      expect(find.text('Streamer mode'), findsOneWidget);
      expect(find.text('Version'), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      await close(tester);
    });

    testWidgets('a part there is none of shows the front', (tester) async {
      await pumpSettings(
        tester,
        size: const Size(360, 780),
        touch: true,
        startAt: 'Nothing',
      );
      expect(find.byType(SettingsPartList), findsOneWidget);
      await close(tester);
    });

    testWidgets('the search shows what it finds, and Clear the parts again', (
      tester,
    ) async {
      await pumpSettings(tester, size: const Size(360, 780), touch: true);
      await tester.enterText(find.byType(EditableText), 'nsfw');
      await tester.pump();
      expect(find.text('Streamer mode'), findsOneWidget);
      expect(find.byType(SettingsSection), findsOneWidget);
      expect(find.byType(SettingsPartList), findsNothing);
      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.byType(SettingsSection), findsNothing);
      expect(find.byType(SettingsPartList), findsOneWidget);
      await close(tester);
    });

    testWidgets('a touch tablet keeps all parts on the one page', (
      tester,
    ) async {
      await pumpSettings(tester, size: const Size(1280, 800), touch: true);
      expect(find.byType(SettingsList), findsOneWidget);
      expect(find.byType(SettingsSection), findsNWidgets(6));
      await close(tester);
    });
  });

  testWidgets('large text on a narrow phone fits', (tester) async {
    await pumpSettings(
      tester,
      size: const Size(320, 3600),
      sync: _at(SyncPhase.waiting),
      copies: copies,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(Pressable), findsWidgets);
    await close(tester);
  });
}
