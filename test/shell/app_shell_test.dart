import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/focus_ring.dart';
import 'package:konsou/shell/quick_search_field.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/shell/app_shell.dart';
import 'package:konsou/shell/maximize_button_link.dart';
import 'package:konsou/shell/window_buttons.dart';
import 'package:konsou/shell/window_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../support/pump_widget.dart';

import '../support/render_png.dart' show loadAppFonts;

// the title bar's search is the one field box in the shell
final searchMark = find.byKey(QuickSearchField.boxKey);

Color? fillOf(WidgetTester tester, Finder box) =>
    (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color;

void main() {
  // the shell around nothing, in a window [width] by 300
  Future<void> pumpShell(
    WidgetTester tester, {
    double width = 1100,
    Future<void> Function()? beforeClose,
    WindowMemory? Function()? readPlace,
  }) async {
    await loadAppFonts();
    setWindow(tester, Size(width, 300));
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: Size(width, 300)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AppShell(
            openSupport: () {},
            beforeClose: beforeClose,
            readPlace: readPlace ?? () => null,
            child: Container(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  // An aligned Container once filled the whole bar, so its fill hid the
  // wordmark, the bell, the heart and the window buttons.
  for (final width in [900.0, 1100.0, 1600.0]) {
    testWidgets('the search box keeps its own size at a window $width wide', (
      tester,
    ) async {
      await pumpShell(tester, width: width);
      final well = searchMark;
      final size = tester.getSize(well);
      expect(size.width, Tokens.quickSearchWidth);
      expect(size.height, Tokens.quickSearchHeight);
      // centred in the window
      expect(tester.getCenter(well).dx, closeTo(width / 2, 1));
    });
  }

  // Alt F4, the taskbar and the window menu reach the shell as a close
  // event; they once skipped the last sync, which only the button ran.
  for (final way in ['the close button', 'a close from Windows']) {
    testWidgets('$way hides the window, runs the last step, then quits', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final steps = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('window_manager'),
        (call) async {
          if (call.method == 'hide' || call.method == 'destroy') {
            steps.add(call.method);
          }
          return null;
        },
      );
      await pumpShell(tester, beforeClose: () async => steps.add('last step'));
      if (way == 'the close button') {
        await tester.tap(find.bySemanticsLabel('Close'));
        // a second click while it shuts down does nothing
        await tester.tap(find.bySemanticsLabel('Close'));
      } else {
        for (final listener in windowManager.listeners) {
          listener.onWindowClose();
        }
      }
      await tester.pumpAndSettle();
      expect(steps, ['hide', 'last step', 'destroy']);
    });
  }

  // Windows owns the maximize button's pointer (for Snap Layouts) and says
  // what it is doing; the button has to draw it.
  testWidgets('the maximize button lights when Windows says it is hovered', (
    tester,
  ) async {
    await pumpShell(tester);
    FlatKey key() => tester.widget<FlatKey>(
      find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is WindowButton && widget.glyph == WindowGlyph.maximize,
        ),
        matching: find.byType(FlatKey),
      ),
    );
    Future<void> say(MaximizeButtonState state) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        maximizeButtonChannel.name,
        maximizeButtonChannel.codec.encodeMethodCall(
          MethodCall('maximizeButtonState', state.index),
        ),
        (_) {},
      );
      await tester.pump();
    }

    expect(key().lit, isFalse);
    await say(MaximizeButtonState.hovered);
    expect(key().lit, isTrue);
    await say(MaximizeButtonState.pressed);
    expect(key().sunk, isTrue);
    await say(MaximizeButtonState.none);
    expect(key().lit, isFalse);
    expect(key().sunk, isFalse);
  });

  group('F11', () {
    const normal = Rect.fromLTWH(40, 50, 1100, 700);
    const screen = Rect.fromLTWH(0, 0, 1600, 900);
    // a window that covers the screen while it is full screen
    late Rect bounds;
    late bool maximized;
    late List<String> calls;
    late List<Object?> buttonWidths;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      bounds = normal;
      maximized = false;
      calls = [];
      buttonWidths = [];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('window_manager'),
        (call) async {
          if (call.method == 'setFullScreen') {
            final on = (call.arguments as Map)['isFullScreen'] as bool;
            calls.add(on ? 'full' : 'back');
            bounds = on ? screen : normal;
          }
          if ([
            'maximize',
            'unmaximize',
            'minimize',
            'popUpWindowMenu',
          ].contains(call.method)) {
            calls.add(call.method);
          }
          return null;
        },
      );
      messenger.setMockMethodCallHandler(maximizeButtonChannel, (call) async {
        buttonWidths.add((call.arguments as Map)['width']);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(maximizeButtonChannel, null),
      );
    });

    Future<void> pressF11(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.f11);
      await tester.pumpAndSettle();
    }

    // past the start, when window events are not saved yet
    Future<void> pumpStarted(WidgetTester tester) async {
      await pumpShell(
        tester,
        readPlace: () => WindowMemory(
          size: bounds.size,
          position: bounds.topLeft,
          maximized: maximized,
        ),
      );
      await tester.pump(Timings.windowRestoreSettle);
      await tester.pumpAndSettle();
    }

    void tell(void Function(WindowListener listener) event) =>
        windowManager.listeners.forEach(event);

    testWidgets('goes to full screen and back, once however long it is held', (
      tester,
    ) async {
      await pumpStarted(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.f11);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.f11);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.f11);
      await tester.pumpAndSettle();
      expect(calls, ['full']);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(calls, ['full']);
      await pressF11(tester);
      expect(calls, ['full', 'back']);
    });

    testWidgets('never saves the full screen size', (tester) async {
      await pumpStarted(tester);
      // moved, and full screen before that was saved
      final moved = normal.shift(const Offset(90, 30));
      bounds = moved;
      tell((listener) => listener.onWindowMoved());
      await pressF11(tester);
      tell((listener) => listener.onWindowMoved());
      tell((listener) => listener.onWindowResized());
      await tester.pump(Timings.windowSaveDelay);
      await tester.pumpAndSettle();
      final saved = await WindowMemory.load();
      expect(saved!.position & saved.size, moved);
      expect(saved.maximized, isFalse);
    });

    testWidgets('closing from full screen keeps the size from before', (
      tester,
    ) async {
      await pumpStarted(tester);
      await pressF11(tester);
      tell((listener) => listener.onWindowResized());
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      final saved = await WindowMemory.load();
      expect(saved!.position & saved.size, normal);
    });

    // Win+Shift+Arrow and Win+Arrow move a window and nothing says so
    testWidgets('a place nothing told of is kept by a close and by full '
        'screen', (tester) async {
      await pumpStarted(tester);
      final moved = normal.shift(const Offset(1600, 0));
      bounds = moved;
      await pressF11(tester);
      var saved = await WindowMemory.load();
      expect(saved!.position & saved.size, moved);
      await pressF11(tester);
      bounds = normal;
      maximized = true;
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      saved = await WindowMemory.load();
      expect(saved!.position & saved.size, normal);
      expect(saved.maximized, isTrue);
    });

    // the menu has Move in it, which takes a full screen window off the screen
    testWidgets('a right click on its title bar opens no window menu', (
      tester,
    ) async {
      await pumpStarted(tester);
      Future<void> rightClick() async {
        calls.clear();
        await tester.tapAt(const Offset(200, 10), buttons: kSecondaryButton);
        await tester.pumpAndSettle();
      }

      await rightClick();
      expect(calls, ['popUpWindowMenu']);
      await pressF11(tester);
      await rightClick();
      expect(calls, isEmpty);
      await pressF11(tester);
      await rightClick();
      expect(calls, ['popUpWindowMenu']);
    });

    testWidgets('a maximized window is still maximized after it, and the '
        'restore that follows is noticed', (tester) async {
      await const WindowMemory(
        size: Size(1100, 700),
        position: Offset(40, 50),
        maximized: true,
      ).save();
      maximized = true;
      await pumpStarted(tester);
      await pressF11(tester);
      await pressF11(tester);
      expect((await WindowMemory.load())!.maximized, isTrue);
      expect(find.bySemanticsLabel('Restore'), findsOneWidget);
      // the window package reports the first restore after full screen as
      // leaving full screen
      maximized = false;
      tell((listener) => listener.onWindowLeaveFullScreen());
      await tester.pump(Timings.windowSaveDelay);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Maximize'), findsOneWidget);
      expect((await WindowMemory.load())!.maximized, isFalse);
    });

    testWidgets('the restore button leaves full screen, and Windows has the '
        'button back after', (tester) async {
      await pumpStarted(tester);
      await pressF11(tester);
      // Windows would maximize or restore the full screen window itself
      expect(buttonWidths, [0.0]);
      await tester.tap(find.bySemanticsLabel('Restore'));
      await tester.pumpAndSettle();
      expect(calls, ['full', 'back']);
      expect(buttonWidths, [0.0, Tokens.windowButtonWidth]);
    });

    // a full screen window ignores a minimize
    testWidgets('minimize leaves full screen first', (tester) async {
      await pumpStarted(tester);
      await tester.tap(find.bySemanticsLabel('Minimize'));
      await tester.pumpAndSettle();
      expect(calls, ['minimize']);
      calls.clear();
      await pressF11(tester);
      await tester.tap(find.bySemanticsLabel('Minimize'));
      await tester.pumpAndSettle();
      expect(calls, ['full', 'back', 'minimize']);
    });
  });

  testWidgets(
    'the closed search is ringed by the keyboard and opens on Enter',
    (tester) async {
      var opened = 0;
      await pumpWidget(
        tester,
        SizedBox(
          width: 900,
          height: Tokens.barHeight,
          child: Shortcuts(
            shortcuts: WidgetsApp.defaultShortcuts,
            child: QuickSearchField(onOpen: () => opened++),
          ),
        ),
      );
      final ring = find.descendant(
        of: find.byType(QuickSearchField),
        matching: find.byType(FocusRing),
      );
      expect(tester.widget<FocusRing>(ring).on, isFalse);
      focusAround(tester, searchMark);
      await tester.pump();
      await tester.pump();
      expect(tester.widget<FocusRing>(ring).on, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(opened, 1);
    },
  );

  testWidgets('hovering the search box lights it', (tester) async {
    await pumpShell(tester);
    final mark = searchMark;
    expect(fillOf(tester, mark), Tokens.fieldFill);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(5, 250));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(mark));
    await tester.pump();
    expect(fillOf(tester, mark), Tokens.fieldHover);
    await mouse.moveTo(const Offset(5, 250));
    await tester.pump();
    expect(fillOf(tester, mark), Tokens.fieldFill);
  });
}
