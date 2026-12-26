import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/open_support.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/support_actions.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/screens/support/nekomimi_acts.dart';
import 'package:konsou/screens/support/nekomimi_goodbye.dart';
import 'package:konsou/screens/support/nekomimi_stage.dart';
import 'package:konsou/screens/support/support_keys.dart';
import 'package:konsou/screens/support/support_page.dart';
import 'package:konsou/screens/support/support_panel.dart';
import 'package:konsou/screens/support/support_words.dart';
import 'package:konsou/shell/app_rail.dart' show watchingPath;
import 'package:konsou/shell/side_menu.dart';
import 'package:konsou/shell/support_key.dart';

import '../../support/nekomimi_page.dart';
import '../../support/phone_app.dart';
import '../../support/semantics_spy.dart';
import '../../support/semantics_tree.dart';

class _FakeServices extends Fake implements Services {
  @override
  Future<void> comeBack() async {}
}

void main() {
  SemanticsSpyBinding();

  const upright = Size(360, 780);
  const onSide = Size(780, 360);
  const pc = Size(1280, 800);
  const upBars = EdgeInsets.only(top: 24, bottom: 16);

  // what the keys called, and whether the browser opens
  late List<String> calls;
  late bool opens;
  setUp(() {
    calls = [];
    opens = true;
    orphans.clear();
  });

  // he never rests for long, so the app is waited for by the clock
  Future<void> wait(WidgetTester tester, int tenths) async {
    for (var i = 0; i < tenths; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<PhoneApp> pump(
    WidgetTester tester, {
    Size size = upright,
    EdgeInsets bars = EdgeInsets.zero,
    double textScale = 1,
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      touch: size != pc && size.width < 900,
      textScale: textScale,
      more: [
        nekomimiLuckProvider.overrideWithValue(SetLuck()),
        servicesProvider.overrideWithValue(_FakeServices()),
        supportActionsProvider.overrideWithValue(
          SupportActions(
            openBrowser: (url) async {
              calls.add('browser');
              if (!opens) throw PlatformException(code: 'none');
            },
            shareText: (text) async => calls.add(text),
            say: (message) => calls.add(message.text),
          ),
        ),
      ],
    );
    // his clocks end with the page
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    return app;
  }

  Future<PhoneApp> open(
    WidgetTester tester, {
    Size size = upright,
    EdgeInsets bars = EdgeInsets.zero,
    double textScale = 1,
  }) async {
    final app = await pump(
      tester,
      size: size,
      bars: bars,
      textScale: textScale,
    );
    openSupport(tester.element(find.byType(LibraryScreen)));
    await wait(tester, 30);
    return app;
  }

  Finder key(String label) => find.bySemanticsLabel(label);

  group('on the PC', () {
    testWidgets('the heart opens the page and Back leaves it', (tester) async {
      final app = await pump(tester, size: pc);
      await tester.tap(find.byType(SupportKey));
      await wait(tester, 10);
      expect(find.byType(SupportPage), findsOneWidget);
      // a second press opens no second page
      await tester.tap(find.byType(SupportKey));
      await wait(tester, 10);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await wait(tester, 10);
      expect(find.byType(SupportPage), findsNothing);
      expect(app.router.state.uri.path, isNot(supportPath));
      expect(app.router.canPop(), isFalse);
    });

    testWidgets('the rail leaves it too', (tester) async {
      final app = await pump(tester, size: pc);
      await tester.tap(find.byType(SupportKey));
      await wait(tester, 10);
      await tester.tap(key('Watching').first);
      await wait(tester, 10);
      expect(find.byType(SupportPage), findsNothing);
      expect(app.router.state.uri.path, watchingPath);
    });
  });

  group('on a phone', () {
    testWidgets('the menu opens the panel, and Back returns to the menu', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(key('Menu'));
      await wait(tester, 10);
      await tester.tap(find.text('Support Konsou'));
      await wait(tester, 10);
      expect(find.byType(SupportPanel), findsOneWidget);
      await tester.binding.handlePopRoute();
      await wait(tester, 10);
      expect(find.byType(SupportPanel), findsNothing);
      expect(find.byType(SideMenu), findsOneWidget);
    });

    testWidgets('Close, Escape and a pull from its top close it', (
      tester,
    ) async {
      final app = await open(tester);
      Future<void> openAgain() async {
        await wait(tester, 10);
        expect(find.byType(SupportPanel), findsNothing);
        unawaited(app.router.push(supportPath));
        await wait(tester, 10);
      }

      await tester.tap(key('Close'));
      await openAgain();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await openAgain();
      await tester.timedDragFrom(
        const Offset(180, 60),
        const Offset(0, 500),
        const Duration(seconds: 1),
      );
      await openAgain();
    });

    testWidgets('it shows once that there is more under its foot', (
      tester,
    ) async {
      double from() => Scrollable.of(
        tester.element(
          find.descendant(
            of: find.byType(SupportPanel),
            matching: find.text(supportHeading),
          ),
        ),
      ).position.pixels;
      Future<double> watch() async {
        var most = 0.0;
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          most = max(most, from());
        }
        return most;
      }

      await pump(tester);
      openSupport(tester.element(find.byType(LibraryScreen)));
      await tester.pump();
      expect(await watch(), closeTo(Tokens.scrollPeek, 1));
      expect(from(), 0);
      expect(await watch(), 0);
    });

    testWidgets('its words scroll and the panel stays', (tester) async {
      await open(tester);
      final heading = find.descendant(
        of: find.byType(SupportPanel),
        matching: find.text(supportHeading),
      );
      final panel = tester.getRect(find.byType(SupportPanel));
      final from = tester.getTopLeft(heading).dy;
      await tester.drag(find.text(supportMessage.first), const Offset(0, -90));
      await wait(tester, 5);
      expect(tester.getTopLeft(heading).dy, lessThan(from - 40));
      expect(tester.getRect(find.byType(SupportPanel)), panel);
    });

    testWidgets('it keeps clear of the clock, the camera and the strip for '
        'swipes', (tester) async {
      for (final (size, bars) in const [
        (upright, upBars),
        (onSide, EdgeInsets.only(left: 40, top: 24, right: 48, bottom: 16)),
      ]) {
        await open(tester, size: size, bars: bars);
        final room = bars.deflateRect(Offset.zero & size);
        for (final part in [
          find.byType(DonateKey),
          find.byType(DonateAddress),
          key('Close'),
          key('Star'),
        ]) {
          final place = tester.getRect(part);
          expect(
            room.expandToInclude(place),
            room,
            reason: '$part at $size is at $place',
          );
        }
      }
    });

    testWidgets('every key takes a whole finger', (tester) async {
      for (final size in [upright, onSide]) {
        await open(tester, size: size);
        final keys = find.descendant(
          of: find.byType(SupportPanel),
          matching: find.byType(Pressable),
        );
        expect(keys, findsNWidgets(4));
        for (final box in keys.evaluate()) {
          final room = tester.getSize(find.byWidget(box.widget));
          expect(room.shortestSide, greaterThanOrEqualTo(Tokens.touchTarget));
        }
      }
    });

    testWidgets('Tab stays in the panel, and the focus goes back after it', (
      tester,
    ) async {
      final app = await open(tester);
      final inPanel = find.byType(SupportPanel).evaluate().single;
      bool holds() {
        var found = false;
        FocusManager.instance.primaryFocus?.context?.visitAncestorElements(
          (element) => !(found = element == inPanel),
        );
        return found;
      }

      for (var i = 0; i < 9; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(holds(), isTrue, reason: 'after ${i + 1} Tabs');
      }
      app.router.pop();
      await wait(tester, 10);
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(ModalRoute.of(focused)!.isCurrent, isTrue);
    });

    testWidgets('a screen reader gets its name, then all of it in order', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(getRouteName(tester), supportHeading);
      final said = [
        for (final node in listNodes(tester))
          if (node.label.isNotEmpty) node.label,
      ];
      final order = [
        supportHeading,
        ...supportMessage,
        supportSignature,
        'Donate on Ko-fi',
        'ko-fi.com/ashenvii_michealwarren',
        'A once-off donation, any amount.',
        'Share with friends',
        'Star',
      ].map(said.indexOf).toList();
      expect(order, isNot(contains(-1)), reason: '$said');
      expect(order, [...order]..sort());
      expect(said, contains('Close'));
      // the page under it is out of reach
      expect(said, isNot(contains('Discover')));
      handle.dispose();
    });

    testWidgets('a screen reader keeps a whole tree as it comes and goes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await tester.tap(key('Menu'));
      await wait(tester, 10);
      spyStep = 'opening';
      await tester.tap(find.text('Support Konsou'));
      await wait(tester, 10);
      expect(nodesLabelled(tester, 'Import and export'), 0);
      spyStep = 'leaving';
      await tester.tap(key('Close'));
      await wait(tester, 20);
      expect(nodesLabelled(tester, 'Import and export'), 1);
      expect(orphans, isEmpty);
      handle.dispose();
    });
  });

  testWidgets('Share and Star do what they say', (tester) async {
    await open(tester);
    await tester.tap(key('Share with friends'));
    expect(calls, [shareLine]);
    await tester.tap(key('Star'));
    expect(calls.last, 'browser');
  });

  group('Donate', () {
    bool isAway(WidgetTester tester) =>
        tester.widget<NekomimiStage>(find.byType(NekomimiStage)).away;

    testWidgets('he holds still until the app is back in front', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(key('Donate on Ko-fi'));
      await tester.pump();
      expect(calls, ['browser']);
      expect(isAway(tester), isTrue);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(isAway(tester), isFalse);
    });

    testWidgets('a browser that will not open says so and lets him go', (
      tester,
    ) async {
      opens = false;
      await open(tester);
      await tester.tap(key('Donate on Ko-fi'));
      await wait(tester, 2);
      expect(calls, ['browser', "Couldn't open your browser"]);
      expect(isAway(tester), isFalse);
    });
  });

  group('the goodbye', () {
    testWidgets('he waves over the page after it, and takes no press', (
      tester,
    ) async {
      final app = await open(tester);
      expect(find.byType(NekomimiGoodbye), findsNothing);
      app.router.pop();
      await wait(tester, 10);
      expect(find.byType(NekomimiGoodbye), findsOneWidget);
      expect(find.byType(LibraryScreen), findsOneWidget);
      expect(find.byType(NekomimiGoodbye).hitTestable(), findsNothing);
      await wait(tester, 80);
      expect(find.byType(NekomimiGoodbye), findsNothing);
    });

    testWidgets('he is gone when Support opens again', (tester) async {
      final app = await open(tester);
      app.router.pop();
      await wait(tester, 10);
      unawaited(app.router.push(supportPath));
      await wait(tester, 2);
      expect(find.byType(NekomimiGoodbye), findsNothing);
    });

    testWidgets('with animations off he does not come', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      final app = await open(tester);
      app.router.pop();
      await tester.pump();
      await tester.pump();
      expect(find.byType(SupportPanel), findsNothing);
      expect(find.byType(NekomimiGoodbye), findsNothing);
    });
  });

  for (final (size, textScale) in const [
    (upright, 1.0),
    (upright, 2.0),
    (Size(320, 568), 1.0),
    (Size(320, 568), 2.0),
    (onSide, 2.0),
    (Size(568, 320), 2.0),
    (Size(960, 600), 1.0),
    (Size(960, 600), 2.0),
    (Size(2560, 1440), 1.0),
  ]) {
    testWidgets('it fits $size with text at $textScale, to its last word', (
      tester,
    ) async {
      await open(tester, size: size, textScale: textScale);
      expect(tester.takeException(), isNull);
      final last = find.text(supportSignature);
      await tester.ensureVisible(last);
      await wait(tester, 3);
      final foot = tester.getRect(find.byType(DonateKey));
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(foot.top));
      expect(tester.getRect(last).top, greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
    });
  }
}
