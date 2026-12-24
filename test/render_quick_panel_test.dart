import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/score_key.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/card_details.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import 'support/render_png.dart';
import 'support/library_rows.dart';
import 'support/pump_widget.dart';

/// Renders the quick panel as it stands, at twice the size, for looking at
/// its alignment: plain, dropped, rewatching, not linked, and with Your score
/// open.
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
  }) => buildRow(
    'a',
    name: name,
    status: EntryStatus.parse(status),
    episodesWatched: watched,
    episodes: episodes,
    mediaType: 'tv',
    startDate: '2023-09-29',
    malId: 1,
    malScore: 9.29,
    score: score,
  );

  Widget panel(LibraryRow row, ValueChanged<EntryStatus> onStatus) =>
      QuickPanel(
        row: row,
        details: CardDetails.forRow(row, details: details(row.name)),
        onStatus: onStatus,
        onMinus: (_) {},
        onPlus: (_) {},
        onSetEpisodes: (_) {},
        onOpen: () {},
        onRemove: () {},
        onClose: () {},
      );

  Future<void> shoot(
    WidgetTester tester,
    String name,
    LibraryRow row, {
    bool openScore = false,
    double textScale = 1,
  }) async {
    await loadAppFonts();
    const size = Size(760, 700);
    setWindow(tester, size);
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
                            child: panel(row, (_) {}),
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
    if (openScore) {
      await tester.tap(find.byType(ScoreKey));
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
    await shoot(tester, 'dropped', row('dropped'));
    await shoot(tester, 'score', row('watching'), openScore: true);
    await shoot(
      tester,
      'long',
      row(
        'dropped',
        name: 'Kono Subarashii Sekai ni Shukufuku wo! 3: Bonus Episode Collection',
        watched: 1050,
        episodes: 1122,
        score: 10,
      ),
    );
    await shoot(tester, 'none', row('watching', watched: 0, episodes: null));
    await shoot(tester, 'rewatching', row('rewatching'));
    await shoot(tester, 'large', row('on_hold'), textScale: 1.5);
  }, skip: folder == null);

  // the press, the stamp and the Nekomimi changing places, 1 every 16 ms
  testWidgets('render a status being picked frame by frame', (tester) async {
    await loadAppFonts();
    setWindow(tester, const Size(460, 640));
    final key = GlobalKey();
    var status = 'watching';
    await tester.pumpWidget(
      ProviderScope(
        child: shotFrame(
          key,
          ColoredBox(
            color: Tokens.ground,
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (context) => StatefulBuilder(
                    builder: (context, setState) => Align(
                      child: panel(
                        row(status),
                        (picked) => setState(() => status = picked.value),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          style: const TextStyle(fontFamily: Tokens.sans, color: Tokens.ink),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final shoot = frameShooter(tester, key, '$folder/pick');
    Directory('$folder/pick').createSync(recursive: true);
    await shoot();
    final press = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Completed')),
    );
    await shootFrames(tester, shoot, 5);
    await press.up();
    await shootFrames(tester, shoot, 34);
  }, skip: folder == null);
}
