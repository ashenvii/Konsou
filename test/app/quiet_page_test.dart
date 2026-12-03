import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/quiet_page.dart';
import 'package:konsou/components/cover_hero.dart';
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
      child: const ColoredBox(color: Tokens.pop),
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
}
