import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/quiet_page.dart';
import 'package:konsou/components/cover_hero.dart';
import 'package:konsou/components/faded.dart';
import 'package:konsou/components/app_popover.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/library_row_menu.dart';

import 'support/render_png.dart';

/// Renders the quick panel's lift and a cover flying into a title's page as
/// numbered frames, 1 every 16 ms, for looking at the motion. The cards are
/// coloured blocks standing in for covers; the menu, the grey, the dim and
/// the page are the real ones. Does nothing in `check`. Set KONSOU_SHOTS to
/// an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  const colours = [
    Tokens.pop,
    Tokens.star,
    Tokens.popSlab,
    Tokens.red,
    Tokens.inkSoft,
  ];
  const cardWidth = 120.0;

  LibraryRow row(String id) => LibraryRow(
    current: LibraryEntry(
      entryId: id,
      name: 'Title $id',
      status: EntryStatus.watching,
      episodesWatched: 2,
      addedAt: 0,
      changedAt: 0,
      episodes: 12,
    ),
    entryIds: [id],
    addedAt: 0,
    changedAt: 0,
  );

  Widget cover(int i, {double width = cardWidth}) => SizedBox(
    width: width,
    height: width * 3 / 2,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colours[i], Tokens.ground],
        ),
      ),
    ),
  );

  Widget frame(GlobalKey key, Widget child) => RepaintBoundary(
    key: key,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTextStyle(
        style: const TextStyle(fontFamily: Tokens.sans, color: Tokens.ink),
        child: ColoredBox(color: Tokens.chassisTop, child: child),
      ),
    ),
  );

  Future<void> Function() shooter(
    WidgetTester tester,
    GlobalKey key,
    String sub,
  ) {
    var n = 0;
    Directory('$folder/$sub').createSync(recursive: true);
    return () => capturePng(
      tester,
      key,
      '$folder/$sub/f${(n++).toString().padLeft(3, '0')}.png',
    );
  }

  testWidgets('render the quick panel lift frame by frame', (tester) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = const Size(760, 330)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    late VoidCallback open;
    late PopoverHandle panel;
    await tester.pumpWidget(
      ProviderScope(
        child: frame(
          key,
          Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Consumer(
                  builder: (context, ref, _) {
                    final panels = ref.watch(libraryPanelOpenProvider);
                    final dimmed = panels.up > panels.leaving;
                    return Padding(
                      padding: const EdgeInsets.all(Tokens.space5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < 5; i++) ...[
                            SizedBox(
                              width: cardWidth,
                              child: LibraryRowMenu(
                                row: row('$i'),
                                onOpen: (_) {},
                                grid: true,
                                builder: (context, handle, held) => Builder(
                                  builder: (context) {
                                    if (i == 0) {
                                      panel = handle;
                                      open = () => openQuickPanel(
                                        context,
                                        handle,
                                        grid: true,
                                      );
                                    }
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Faded(
                                          on: dimmed && !handle.isOpen,
                                          child: cover(i),
                                        ),
                                        const SizedBox(height: Tokens.space1),
                                        Text('Title $i'),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: Tokens.space4),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final shoot = shooter(tester, key, 'lift');
    await shoot();
    open();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
    panel.close();
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shoot();
    }
  }, skip: folder == null);

  for (final reduced in [true, false]) {
    testWidgets('render a cover flying to its page frame by frame '
        '(${reduced ? 'before' : 'after'})', (tester) async {
      await loadAppFonts();
      tester.view
        ..physicalSize = const Size(640, 330)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => QuietPage(
              child: ColoredBox(
                color: Tokens.chassisTop,
                child: Padding(
                  padding: const EdgeInsets.all(Tokens.space5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CoverHero(entryId: '$i', child: cover(i)),
                            const SizedBox(height: Tokens.space1),
                            Text('Title $i'),
                          ],
                        ),
                        const SizedBox(width: Tokens.space4),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/title',
            pageBuilder: (context, state) => QuietPage(
              fades: true,
              child: ColoredBox(
                color: Tokens.ground,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Tokens.space5,
                    56,
                    Tokens.space5,
                    0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CoverHero(entryId: '1', child: cover(1, width: 160)),
                      const SizedBox(width: Tokens.space5),
                      const Text(
                        'Title 1',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        frame(
          key,
          MediaQuery(
            data: MediaQueryData(
              size: const Size(640, 330),
              disableAnimations: reduced,
            ),
            child: WidgetsApp.router(
              debugShowCheckedModeBanner: false,
              color: Tokens.ground,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final shoot = shooter(tester, key, reduced ? 'flyb' : 'flya');
      await shoot();
      router.push('/title');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        await shoot();
      }
      router.pop();
      for (var i = 0; i < 28; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        await shoot();
      }
    }, skip: folder == null);
  }
}
