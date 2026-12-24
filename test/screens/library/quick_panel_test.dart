import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/nekomimi_peek.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import '../../support/pump_widget.dart';
import '../../support/render_png.dart';

LibraryRow row({
  String status = 'watching',
  int seasons = 1,
  int watched = 3,
}) => LibraryRow(
  current: LibraryEntry(
    entryId: 'a',
    name: 'Frieren',
    status: EntryStatus.parse(status),
    episodesWatched: watched,
    episodes: 28,
    addedAt: 0,
    changedAt: 0,
  ),
  entryIds: [for (var i = 0; i < seasons; i++) 'e$i'],
  addedAt: 0,
  changedAt: 0,
  seasonsDone: seasons > 1 ? 0 : null,
  seasonsTotal: seasons > 1 ? seasons : null,
  seasonNumber: seasons > 1 ? 1 : null,
);

void main() {
  late List<String> taken;
  final words = [for (final status in QuickPanel.keyed) status.label];

  Future<void> pumpPanel(
    WidgetTester tester,
    LibraryRow row, {
    bool listed = true,
    Size size = const Size(800, 900),
    double textScale = 1,
    bool sheet = false,
  }) async {
    taken = [];
    await loadAppFonts();
    setWindow(tester, size);
    final scaler = TextScaler.linear(textScale);
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: MediaQueryData(size: size, textScaler: scaler),
          child: Directionality(
            textDirection: TextDirection.ltr,
            // a new overlay each time, as its entries are only read once
            child: Overlay(
              key: UniqueKey(),
              initialEntries: [
                OverlayEntry(
                  builder: (context) => Align(
                    alignment: Alignment.topLeft,
                    child: QuickPanel(
                      row: row,
                      listed: listed,
                      sheet: sheet,
                      details: const SizedBox(
                        height: 200,
                        child: Text('Details'),
                      ),
                      onStatus: (status) => taken.add('status ${status.name}'),
                      onMinus: row.episodesWatched == 0
                          ? null
                          : (_) => taken.add('minus'),
                      onPlus: (_) => taken.add('plus'),
                      onSetEpisodes: (count) => taken.add('set $count'),
                      onOpen: () => taken.add('open'),
                      onRemove: () => taken.add('remove'),
                      onClose: () => taken.add('close'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Finder statusKey(String label) =>
      find.byWidgetPredicate((w) => w is Pressable && w.label == label);

  bool lit(WidgetTester tester, String label) => tester
      .widget<FlatKey>(
        find.descendant(of: statusKey(label), matching: find.byType(FlatKey)),
      )
      .on;

  testWidgets('a title not on the list lights no status and holds its edits', (
    tester,
  ) async {
    await pumpPanel(
      tester,
      row(status: 'plan_to_watch', watched: 0),
      listed: false,
    );
    for (final status in words) {
      expect(lit(tester, status), isFalse);
    }
    // a status adds it
    await tester.tap(statusKey('Planned'));
    await tester.pump();
    expect(taken, ['status planned']);
    // the rest waits for the title to be on the list
    taken.clear();
    await tester.tap(find.text('Remove from list'));
    await tester.tap(find.bySemanticsLabel('One episode more'));
    await tester.tap(statusKey('Your score'));
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    expect(taken, isEmpty);
    // Open details still works
    await tester.tap(find.text('Open details'));
    await tester.pump();
    expect(taken, ['open', 'close']);
  });

  testWidgets('the top, the edits, Open details, then Remove last', (
    tester,
  ) async {
    await pumpPanel(tester, row(status: 'plan_to_watch'));
    expect(
      tester.getSize(find.byType(QuickPanel)).width,
      Tokens.titlePanelWidth,
    );
    for (final status in words) {
      expect(statusKey(status), findsOneWidget);
    }
    final order = [
      'Details',
      'Watching',
      'Episode',
      'Your score',
      'Open details',
      'Remove from list',
    ].map((text) => tester.getTopLeft(find.text(text)).dy).toList();
    expect(order, [...order]..sort());
    expect(find.bySemanticsLabel('3 of 28 episodes'), findsOneWidget);
  });

  testWidgets('typing the count leaves the other keys alone', (tester) async {
    await pumpPanel(tester, row());
    await tester.tap(find.bySemanticsLabel('3 of 28 episodes'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pump();
    // no status was set, the title was not removed
    expect(taken, isEmpty);
    await tester.enterText(find.byType(EditableText), '15');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // Enter set the number and did not open the title
    expect(taken, ['set 15']);
  });

  testWidgets('words in the rows start on one line, under the name', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    const left = Tokens.space4;
    for (final text in [
      'Open details',
      'Episode',
      'Your score',
      'Remove from list',
    ]) {
      expect(tester.getTopLeft(find.text(text)).dx, left, reason: text);
    }
  });

  testWidgets('the current status is the lit key', (tester) async {
    await pumpPanel(tester, row(status: 'on_hold'));
    expect(lit(tester, 'On hold'), isTrue);
    expect(lit(tester, 'Watching'), isFalse);
  });

  testWidgets('a title being rewatched says so on the first key', (
    tester,
  ) async {
    await pumpPanel(tester, row(status: 'rewatching'));
    expect(lit(tester, 'Rewatching'), isTrue);
    expect(statusKey('Watching'), findsNothing);
    // its number still puts it back to watching
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    expect(taken, ['status watching']);
  });

  testWidgets('every status word fits its key, on a phone and in large text', (
    tester,
  ) async {
    for (final (width, scale, sheet) in [
      (800.0, 1.0, false),
      (800.0, 1.5, false),
      (360.0, 1.0, true),
      (360.0, 1.5, true),
    ]) {
      await pumpPanel(
        tester,
        row(status: 'rewatching'),
        size: Size(width, 900),
        textScale: scale,
        sheet: sheet,
      );
      expect(tester.takeException(), isNull);
      for (final word in ['Rewatching', 'Completed']) {
        final key = tester.getRect(
          find.descendant(of: statusKey(word), matching: find.byType(FlatKey)),
        );
        final text = tester.getRect(find.text(word));
        expect(text.left, greaterThanOrEqualTo(key.left + Tokens.space1));
        expect(text.right, lessThanOrEqualTo(key.right - Tokens.space1));
      }
    }
  });

  testWidgets('one height for every status', (tester) async {
    final heights = <double>{};
    for (final status in [
      'watching',
      'plan_to_watch',
      'completed',
      'on_hold',
      'dropped',
      'rewatching',
    ]) {
      await pumpPanel(tester, row(status: status));
      heights.add(tester.getSize(find.byType(QuickPanel)).height);
    }
    expect(heights, hasLength(1));
  });

  testWidgets('a status key sets it and the panel stays open', (tester) async {
    await pumpPanel(tester, row());
    await tester.tap(statusKey('Completed'));
    expect(taken, ['status completed']);
  });

  testWidgets('Open details runs and closes, and shows its key', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    expect(find.text(QuickPanel.openKeys), findsOneWidget);
    await tester.tap(find.text('Open details'));
    expect(taken, ['open', 'close']);
  });

  testWidgets('Remove from list runs and closes, and shows its key', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    expect(find.text(QuickPanel.removeKeys), findsOneWidget);
    await tester.tap(find.text('Remove from list'));
    expect(taken, ['remove', 'close']);
  });

  testWidgets('Enter opens, Delete removes', (tester) async {
    await pumpPanel(tester, row());
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taken, ['open', 'close']);
    await pumpPanel(tester, row());
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(taken, ['remove', 'close']);
  });

  testWidgets('minus and plus step the episode, the panel stays', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    await tester.tap(find.bySemanticsLabel('One episode more'));
    await tester.tap(find.bySemanticsLabel('One episode less'));
    expect(taken, ['plus', 'minus']);
  });

  testWidgets('minus does nothing at none', (tester) async {
    await pumpPanel(tester, row(watched: 0));
    await tester.tap(find.bySemanticsLabel('One episode less'));
    expect(taken, isEmpty);
  });

  testWidgets('Delete or a number inside a submenu stays there', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    await tester.tap(statusKey('Your score'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    expect(taken, isEmpty);
  });

  testWidgets('Enter on a focused row presses it, not Open details', (
    tester,
  ) async {
    await pumpPanel(tester, row());
    Focus.of(
      tester.element(
        find.descendant(
          of: statusKey('Planned'),
          matching: find.byType(FlatKey),
        ),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taken, isNot(contains('open')));
  });

  testWidgets('the Nekomimi looks over the status the title has', (
    tester,
  ) async {
    bool up(String label) => tester
        .widget<NekomimiPeek>(
          find.descendant(
            of: statusKey(label),
            matching: find.byType(NekomimiPeek),
          ),
        )
        .up;
    await pumpPanel(tester, row());
    expect([for (final s in words) up(s)], [true, false, false, false, false]);
  });

  testWidgets('keys 1 to 5 set a status, the panel stays', (tester) async {
    await pumpPanel(tester, row());
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad5);
    expect(taken, ['status planned', 'status onHold', 'status dropped']);
  });

  testWidgets('plus on the keyboard adds no episode', (tester) async {
    await pumpPanel(tester, row());
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
    expect(taken, isEmpty);
  });
}
