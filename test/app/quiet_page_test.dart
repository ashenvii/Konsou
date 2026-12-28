import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/quiet_page.dart';
import 'package:konsou/components/cover_hero.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';

void main() {
  testWidgets('a pushed quiet page shows at once and back returns', (
    tester,
  ) async {
    Text words(String text) => Text(text, textDirection: TextDirection.ltr);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => QuietPage(child: words('list')),
        ),
        GoRoute(
          path: '/title',
          pageBuilder: (context, state) => QuietPage(child: words('title')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
    );
    expect(find.text('list'), findsOneWidget);

    router.push('/title');
    await tester.pump();
    await tester.pump();
    expect(find.text('title'), findsOneWidget);
    expect(find.text('list'), findsNothing);
    expect(router.canPop(), isTrue);

    router.pop();
    await tester.pump();
    await tester.pump();
    expect(find.text('list'), findsOneWidget);
    expect(find.text('title'), findsNothing);
  });

  testWidgets('a fading page fades in while the cover flies into it, and '
      'back the other way', (tester) async {
    Widget cover(double size) => SizedBox.square(
      dimension: size,
      child: ColoredBox(color: Tokens.pop),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => QuietPage(
            child: Align(
              alignment: Alignment.topLeft,
              child: CoverHero(entryId: 'a', child: cover(40)),
            ),
          ),
        ),
        GoRoute(
          path: '/title',
          pageBuilder: (context, state) => QuietPage(
            fades: true,
            child: Align(
              alignment: Alignment.bottomRight,
              child: CoverHero(entryId: 'a', child: cover(200)),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
    );

    router.push('/title');
    await tester.pump();
    await tester.pump(Tokens.pageFadeIn ~/ 2);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(Align).last,
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    // halfway, the cover is between its two sizes
    final flying = tester.getSize(find.byType(ColoredBox).last).width;
    expect(flying, inExclusiveRange(40, 200));

    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ColoredBox)).width, 200);

    router.pop();
    await tester.pump();
    await tester.pump(Tokens.pageFadeOut ~/ 2);
    final home = tester.getSize(find.byType(ColoredBox).last).width;
    expect(home, inExclusiveRange(40, 200));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ColoredBox)).width, 40);
  });

  testWidgets('under reduced motion a fading page appears at once', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => const QuietPage(child: SizedBox()),
        ),
        GoRoute(
          path: '/title',
          pageBuilder: (context, state) => const QuietPage(
            fades: true,
            child: Text('title', textDirection: TextDirection.ltr),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: WidgetsApp.router(
          color: const Color(0xFF000000),
          routerConfig: router,
        ),
      ),
    );
    router.push('/title');
    await tester.pump();
    await tester.pump();
    expect(find.text('title'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  double flightOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(FittedBox),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  // a list's cover [small] wide that flies to a picture 400 wide
  Future<GoRouter> pumpFlight(
    WidgetTester tester,
    double small, {
    Widget end = const CoverHero.melting(entryId: 'a'),
  }) async {
    Widget page(Widget child, {bool fades = false}) =>
        Align(alignment: Alignment.topLeft, child: child);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => QuietPage(
            child: page(
              CoverHero(
                entryId: 'a',
                child: SizedBox(
                  key: const Key('cover'),
                  width: small,
                  height: small * 1.5,
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/title',
          pageBuilder: (context, state) => QuietPage(
            fades: true,
            child: page(SizedBox(width: 400, height: 300, child: end)),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
    );
    return router;
  }

  for (final small in [40.0, 120.0]) {
    testWidgets('under a finger a cover $small wide is never seen stretched to '
        'over twice its size, out or home', (tester) async {
      TouchTarget.debugForce = true;
      addTearDown(() => TouchTarget.debugForce = null);
      final router = await pumpFlight(tester, small);
      final flying = find.descendant(
        of: find.byType(FittedBox),
        matching: find.byKey(const Key('cover')),
      );

      // the widest it is seen on the way
      Future<double> fly() async {
        var widest = 0.0;
        await tester.pump();
        for (var time = 0; time < 400; time += 8) {
          if (flying.evaluate().isNotEmpty) {
            final width = tester.getRect(flying).width;
            if (flightOpacity(tester) > 0.01 && width > widest) widest = width;
          }
          await tester.pump(const Duration(milliseconds: 8));
        }
        return widest;
      }

      router.push('/title');
      expect(await fly(), inExclusiveRange(small * 1.2, small * 2.01));
      router.pop();
      expect(await fly(), inExclusiveRange(small * 1.2, small * 2.01));
    });
  }

  testWidgets('a cover flies all the way to the cover on its page', (
    tester,
  ) async {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
    final router = await pumpFlight(
      tester,
      40,
      end: const CoverHero.landing(
        entryId: 'a',
        child: SizedBox.expand(key: Key('page cover')),
      ),
    );
    final flying = find.descendant(
      of: find.byType(FittedBox),
      matching: find.byKey(const Key('cover')),
    );
    router.push('/title');
    await tester.pump();
    await tester.pump();
    var widest = 0.0;
    while (flying.evaluate().isNotEmpty) {
      expect(flightOpacity(tester), 1);
      widest = tester.getRect(flying).width;
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(widest, greaterThan(300));
    expect(find.byKey(const Key('page cover')), findsOneWidget);
  });

  for (final (touch, out, home) in [(true, 300, 250), (false, 420, 360)]) {
    testWidgets('a title page is in after $out ms and out after $home', (
      tester,
    ) async {
      TouchTarget.debugForce = touch;
      addTearDown(() => TouchTarget.debugForce = null);
      final router = await pumpFlight(tester, 40);
      Future<void> takes(int time) async {
        await tester.pump();
        await tester.pump();
        await tester.pump(Duration(milliseconds: time - 1));
        expect(find.byType(FittedBox), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 2));
        await tester.pump();
        expect(find.byType(FittedBox), findsNothing);
      }

      router.push('/title');
      await takes(out);
      await tester.pumpAndSettle();
      router.pop();
      await takes(home);
    });
  }
}
