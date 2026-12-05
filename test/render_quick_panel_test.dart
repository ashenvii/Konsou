import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/card_details.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import 'support/render_png.dart';

/// Renders the quick panel as it stands, at twice the size, for looking at
/// its alignment: plain, with More statuses open, and with Your score open.
/// Does nothing in `check`. Set KONSOU_SHOTS to an output folder and run
/// this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  TitleDetails details(String name) => TitleDetails(
    malId: 1,
    name: name,
    isFull: true,
    fetchedAt: 0,
    mediaType: 'tv',
    airingStatus: 'finished_airing',
    episodes: 28,
    startDate: '2023-09-29',
    synopsis:
        'The demon king is gone and the party goes home. Frieren, an elf who '
        'will outlive them all, starts to learn what those ten years meant.',
  );

  LibraryRow row(
    String status, {
    int? score,
    String name = 'Sousou no Frieren',
    int watched = 9,
    int? episodes = 28,
  }) => LibraryRow(
    current: LibraryEntry(
      entryId: 'a',
      name: name,
      status: EntryStatus.parse(status),
      episodesWatched: watched,
      episodes: episodes,
      mediaType: 'tv',
      startDate: '2023-09-29',
      malId: 1,
      malScore: 9.29,
      score: score,
      addedAt: 0,
      changedAt: 0,
    ),
    entryIds: const ['a'],
    addedAt: 0,
    changedAt: 0,
  );

  Future<void> shoot(
    WidgetTester tester,
    String name,
    LibraryRow row, {
    String? open,
    double textScale = 1,
  }) async {
    await loadAppFonts();
    const size = Size(760, 600);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        child: RepaintBoundary(
          key: key,
          child: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: Tokens.sans,
                  color: Tokens.ink,
                ),
                child: ColoredBox(
                  color: Tokens.ground,
                  child: Overlay(
                    initialEntries: [
                      OverlayEntry(
                        builder: (context) => Padding(
                          padding: const EdgeInsets.all(Tokens.space5),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: QuickPanel(
                              row: row,
                              details: CardDetails.forRow(
                                row,
                                details: details(row.name),
                                fetch: DetailFetch.idle,
                              ),
                              onStatus: (_) {},
                              onMinus: (_) {},
                              onPlus: (_) {},
                              onSetEpisodes: (_) {},
                              onOpen: () {},
                              onRemove: () {},
                              onClose: () {},
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    if (open != null) {
      await tester.tap(find.text(open));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('render the quick panel', (tester) async {
    await shoot(tester, 'panel', row('watching', score: 9));
    await shoot(tester, 'more', row('dropped'), open: 'More statuses');
    await shoot(tester, 'score', row('watching'), open: 'Your score');
    await shoot(
      tester,
      'long',
      row(
        'not_interested',
        name: 'Kono Subarashii Sekai ni Shukufuku wo! 3: Bonus Episode Collection',
        watched: 1050,
        episodes: 1122,
        score: 10,
      ),
    );
    await shoot(tester, 'none', row('watching', watched: 0, episodes: null));
    await shoot(tester, 'large', row('on_hold'), textScale: 1.5);
  }, skip: folder == null);
}
