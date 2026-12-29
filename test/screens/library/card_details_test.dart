import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/screens/library/card_details.dart';

import '../../support/library_rows.dart';
import '../../support/render_png.dart' show loadAppFonts;

const _full = TitleDetails(
  malId: 1,
  name: 'Sousou no Frieren',
  isFull: true,
  fetchedAt: 0,
  airingStatus: 'finished_airing',
  mediaType: 'tv',
  episodes: 28,
  startDate: '2023-09-29',
  synopsis: 'The demon king is gone and the party goes home.',
);

void main() {
  Future<void> pump(
    WidgetTester tester,
    TitleDetails? details, {
    double? malScore = 9.29,
    bool scorePending = false,
    bool notLinked = false,
    int? seasonNumber,
    String name = 'Card name',
    double textScale = 1,
  }) async {
    await loadAppFonts();
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: Tokens.titlePanelWidth * textScale,
              child: CardDetails(
                buildRow(
                  'a',
                  name: name,
                  malId: notLinked ? null : 1,
                  malScore: malScore,
                  scorePending: scorePending,
                  seasonNumber: seasonNumber,
                  seasonsTotal: seasonNumber == null ? null : 3,
                ),
                details: details,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the name over one line of facts and MAL', (tester) async {
    await pump(tester, _full);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
    expect(find.text('TV · 2023 · 28 episodes'), findsOneWidget);
    expect(find.text('9.29'), findsOneWidget);
    // the status is on the lit key, the synopsis on the title page
    expect(find.text(_full.synopsis!), findsNothing);
  });

  testWidgets('a franchise says where it is in place of the episodes', (
    tester,
  ) async {
    await pump(tester, _full, seasonNumber: 2);
    expect(find.text('Season 2 of 3 · TV · 2023'), findsOneWidget);
  });

  testWidgets('one height whatever it holds, growing with the text', (
    tester,
  ) async {
    const long =
        'A name long enough that it runs on past the second line of '
        'the panel, twice over, and is cut there';
    for (final scale in [1.0, 1.5]) {
      for (final (details, notLinked) in [
        (_full, false),
        (null, false),
        (null, true),
      ]) {
        await pump(
          tester,
          details,
          notLinked: notLinked,
          name: long,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(CardDetails)).height,
          Tokens.titlePanelTop * scale,
        );
      }
      // the facts keep their place under a name of two lines
      expect(tester.widget<Text>(find.text(long)).maxLines, 2);
    }
  });

  testWidgets('MAL\'s score is a skeleton until it has been asked for, and '
      '"?" when MAL has none', (tester) async {
    await pump(tester, _full, scorePending: true);
    expect(find.text('9.29'), findsNothing);
    expect(find.byType(Skeleton), findsOneWidget);
    await pump(tester, _full, malScore: null);
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('not linked: no score, and it says so', (tester) async {
    await pump(tester, null, notLinked: true);
    expect(find.text('9.29'), findsNothing);
    expect(find.text(CardDetails.notLinkedNote), findsOneWidget);
  });

  testWidgets('with nothing saved yet the card\'s name heads it', (
    tester,
  ) async {
    await pump(tester, null);
    expect(find.text('Card name'), findsOneWidget);
  });
}
