import 'package:flutter/gestures.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/library/row_marker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:konsou/app/edit_history.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/shell/app_rail.dart';

class _FakeActions implements EntryActions {
  final calls = <String>[];

  @override
  final history = EditHistory();

  @override
  Future<void> undoLast() async => calls.add('undo');

  @override
  Future<void> redoLast() async => calls.add('redo');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ProviderContainer container;

  late _FakeActions actions;

  setUp(() {
    actions = _FakeActions();
    container = ProviderContainer(
      overrides: [entryActionsProvider.overrideWithValue(actions)],
    );
    addTearDown(container.dispose);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    bool libraryOpen = false,
    bool settingsOpen = false,
    Widget child = const SizedBox.expand(),
  }) => tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: AppShortcuts(
          libraryOpen: libraryOpen,
          settingsOpen: settingsOpen,
          child: child,
        ),
      ),
    ),
  );

  test('each shortcut is listed once, with every key that runs it', () {
    final names = [for (final each in appShortcuts) (each.name, each.place)];
    expect(names.toSet(), hasLength(names.length));
    expect(
      appShortcuts.singleWhere((each) => each.name == 'Redo').otherKeys,
      'Ctrl+Shift+Z',
    );
  });

  test('each page of the rail is listed with the keys in its tip', () {
    for (final (index, page) in railDestinations.indexed) {
      expect(page.keys, 'Ctrl+${index + 1}');
      expect(
        appShortcuts.where(
          (each) =>
              each.place == ShortcutPlace.anywhere &&
              each.name == page.label &&
              each.keys == page.keys,
        ),
        hasLength(1),
        reason: page.label,
      );
    }
  });

  test('every status key of the quick panel is listed', () {
    for (final (index, status) in QuickPanel.keyed.indexed) {
      expect(
        appShortcuts.where(
          (each) =>
              each.place == ShortcutPlace.title &&
              each.name == status.label &&
              each.keys == '${index + 1}',
        ),
        hasLength(1),
        reason: status.label,
      );
    }
  });

  testWidgets('Ctrl+Z runs the Undo of the toast showing', (tester) async {
    await pumpApp(tester);
    var undone = 0;
    container
        .read(toastHostProvider.notifier)
        .show(ToastMessage('Marked', undo: () async => undone++));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(undone, 1);
    expect(container.read(toastHostProvider).shown, isNull);
  });

  testWidgets('Alt+4 shows Completed on the Library, and only there', (
    tester,
  ) async {
    Future<void> altFour() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pump();
    }

    await pumpApp(tester);
    await altFour();
    expect(container.read(libraryTabChoiceProvider), LibraryTab.all);
    await pumpApp(tester, libraryOpen: true);
    await altFour();
    expect(container.read(libraryTabChoiceProvider), LibraryTab.completed);
  });

  testWidgets('a status key on a title not on the list puts it there', (
    tester,
  ) async {
    final added = <EntryStatus>[];
    Widget row(String id, ValueChanged<EntryStatus>? onAdd) => Center(
      child: RowMarker(
        entryId: id,
        openMenu: () {},
        onAdd: onAdd,
        child: const SizedBox.square(dimension: 100),
      ),
    );
    await pumpApp(tester, child: row('m7', added.add));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(find.byType(RowMarker)));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    // it has no episodes to add to
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
    expect(added, [EntryStatus.planned]);
    expect(actions.calls, isEmpty);

    // on the list now, under a pointer that did not move
    await pumpApp(tester, child: row('new', null));
    await tester.pump();
    expect(container.read(libraryHoveredRowProvider), 'new');
    expect(container.read(libraryHoveredRowProvider.notifier).onAdd, isNull);
  });

  Future<void> pressControl(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  testWidgets('Ctrl+F asks for the search of the page that is open', (
    tester,
  ) async {
    // the Library's search lasts only while something reads it
    container.listen(libraryFindChoiceProvider, (_, _) {});
    await pumpApp(tester, settingsOpen: true);
    await pressControl(tester, LogicalKeyboardKey.keyF);
    expect(container.read(settingsFindRequestProvider), 1);
    expect(container.read(libraryFindChoiceProvider), isNull);
    await pumpApp(tester, libraryOpen: true);
    await pressControl(tester, LogicalKeyboardKey.keyF);
    expect(container.read(settingsFindRequestProvider), 1);
    expect(container.read(libraryFindChoiceProvider), isNotNull);
  });

  testWidgets('Ctrl+Z with no toast takes back the last edit, Ctrl+Y and '
      'Ctrl+Shift+Z do it again', (tester) async {
    await pumpApp(tester);
    await pressControl(tester, LogicalKeyboardKey.keyZ);
    await pressControl(tester, LogicalKeyboardKey.keyY);
    await pressControl(tester, LogicalKeyboardKey.keyZ, shift: true);
    expect(actions.calls, ['undo', 'redo', 'redo']);
  });

  testWidgets('Ctrl+Z takes back an edit made after the toast showing', (
    tester,
  ) async {
    await pumpApp(tester);
    final step = HistoryStep();
    actions.history
      ..add(step)
      ..add(HistoryStep());
    var undone = 0;
    container
        .read(toastHostProvider.notifier)
        .show(ToastMessage('On hold', undo: () async => undone++, step: step));
    await pressControl(tester, LogicalKeyboardKey.keyZ);
    expect(actions.calls, ['undo']);
    expect(undone, 0);
    container.read(toastHostProvider.notifier).dismiss();
  });

  testWidgets('in a text field the keys are the text field\'s', (tester) async {
    final text = TextEditingController();
    final focus = FocusNode();
    addTearDown(text.dispose);
    addTearDown(focus.dispose);
    await pumpApp(
      tester,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: EditableText(
          controller: text,
          focusNode: focus,
          style: const TextStyle(),
          cursorColor: Tokens.pop,
          backgroundCursorColor: Tokens.pop,
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await pressControl(tester, LogicalKeyboardKey.keyZ);
    await pressControl(tester, LogicalKeyboardKey.keyY);
    expect(actions.calls, isEmpty);
  });

  testWidgets('a toast with no Undo is left alone', (tester) async {
    await pumpApp(tester);
    container.read(toastHostProvider.notifier).show(ToastMessage('Not aired'));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(container.read(toastHostProvider).shown, isNotNull);
    container.read(toastHostProvider.notifier).dismiss();
  });

  test('every shortcut is listed once', () {
    final keys = appShortcuts.map(
      (shortcut) => '${shortcut.keys} ${shortcut.place}',
    );
    expect(keys.toSet().length, appShortcuts.length);
  });

  testWidgets('Ctrl+Z leaves a toast\'s Undo for an edit made after it', (
    tester,
  ) async {
    await pumpApp(tester);
    var undone = 0;
    final before = HistoryStep(after: {'a': null});
    actions.history.add(before);
    container
        .read(toastHostProvider.notifier)
        .show(
          ToastMessage(
            'Saved for later',
            undo: () async => undone++,
            newest: before,
          ),
        );
    actions.history.add(HistoryStep(after: {'a': null}));
    await pressControl(tester, LogicalKeyboardKey.keyZ);
    expect(undone, 0);
    expect(actions.calls, ['undo']);
    container.read(toastHostProvider.notifier).dismiss();
  });
}
