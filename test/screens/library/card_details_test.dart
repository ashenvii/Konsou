import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/library/card_details.dart';

import '../../support/render_png.dart' show loadAppFonts;

const _short = TitleDetails(
  malId: 1,
  name: 'Sousou no Frieren',
  englishName: 'Frieren: Beyond Journey\'s End',
  japaneseName: '葬送のフリーレン',
  isFull: false,
  fetchedAt: 0,
  airingStatus: 'finished_airing',
  mediaType: 'tv',
  episodes: 28,
  startDate: '2023-09-29',
  endDate: '2024-03-22',
  secondsPerEpisode: 1440,
);

const _full = TitleDetails(
  malId: 1,
  name: 'Sousou no Frieren',
  englishName: 'Frieren: Beyond Journey\'s End',
  isFull: true,
  fetchedAt: 0,
  airingStatus: 'finished_airing',
  mediaType: 'tv',
  episodes: 28,
  startDate: '2023-09-29',
  endDate: '2024-03-22',
  secondsPerEpisode: 1440,
  synopsis: 'The demon king is gone and the party goes home.',
  genres: ['Adventure', 'Drama', 'Fantasy'],
);

void main() {
  Future<void> pump(
    WidgetTester tester,
    TitleDetails? details,
    DetailFetch fetch, {
    double? malScore = 9.29,
    bool scorePending = false,
    bool notLinked = false,
    String? season,
    String name = 'Card name',
    EntryStatus? status = EntryStatus.watching,
  }) async {
    // the real fonts: whether the tag fits beside the name depends on them
    await loadAppFonts();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 258,
              child: CardDetails(
                name: name,
                status: status,
                details: details,
                fetch: fetch,
                malScore: malScore,
                scorePending: scorePending,
                notLinked: notLinked,
                season: season,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('name, status tag, one line of facts and MAL, two lines of '
      'synopsis', (tester) async {
    await pump(tester, _full, DetailFetch.idle);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
    expect(find.text('Watching'), findsOneWidget);
    expect(find.text('TV · 2023 · 28 episodes'), findsOneWidget);
    expect(find.text('9.29'), findsOneWidget);
    expect(find.text(_full.synopsis!), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(_full.synopsis!)).maxLines,
      CardDetails.synopsisLines,
    );
  });

  testWidgets('a franchise says where it is in place of the episodes', (
    tester,
  ) async {
    await pump(tester, _full, DetailFetch.idle, season: 'Season 2 of 3');
    expect(find.text('Season 2 of 3 · TV · 2023'), findsOneWidget);
  });

  testWidgets('the status chip sits on the name\'s first line', (tester) async {
    await pump(tester, null, DetailFetch.idle, name: 'Sousou no Frieren');
    final tag = tester.getCenter(find.text('Watching')).dy;
    final name = tester.getRect(find.text('Sousou no Frieren'));
    expect(tag, lessThan(name.center.dy));
    expect(tag, greaterThan(name.top));
  });

  testWidgets('a title not on the list has no tag, not even an Add', (
    tester,
  ) async {
    await pump(tester, _full, DetailFetch.idle, status: null);
    expect(find.text('Add'), findsNothing);
    expect(find.byType(StatusChip), findsNothing);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
  });

  testWidgets('a name cut beside the tag keeps the width, the tag goes under', (
    tester,
  ) async {
    const long = 'A name long enough that it is cut beside the tag';
    await pump(tester, null, DetailFetch.idle, name: long);
    final tag = tester.getRect(find.text('Watching'));
    final name = tester.getRect(find.text(long));
    expect(tag.top, greaterThan(name.bottom));
    expect(name.width, 258);
  });

  testWidgets('one height whatever it holds', (tester) async {
    final heights = <double>{};
    for (final (details, fetch, notLinked) in [
      (_full, DetailFetch.idle, false),
      (_short, DetailFetch.running, false),
      (_short, DetailFetch.offline, false),
      (null, DetailFetch.idle, true),
    ]) {
      await pump(tester, details, fetch, notLinked: notLinked);
      heights.add(tester.getSize(find.byType(CardDetails)).height);
    }
    expect(heights, hasLength(1));
  });

  testWidgets('MAL\'s score is a skeleton until it has been asked for, and '
      '"?" when MAL has none', (tester) async {
    await pump(tester, _full, DetailFetch.idle, scorePending: true);
    expect(find.text('9.29'), findsNothing);
    expect(find.byType(Skeleton), findsOneWidget);
    await pump(tester, _full, DetailFetch.idle, malScore: null);
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('not linked: no score, and the synopsis says so', (tester) async {
    await pump(tester, null, DetailFetch.idle, notLinked: true);
    expect(find.text('9.29'), findsNothing);
    expect(find.text(CardDetails.notLinkedNote), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('while the full fetch runs, the synopsis is skeletons', (
    tester,
  ) async {
    await pump(tester, _short, DetailFetch.running);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
    expect(find.text('TV · 2023 · 28 episodes'), findsOneWidget);
    expect(find.byType(Skeleton), findsNWidgets(CardDetails.synopsisLines));
    expect(find.text(CardDetails.offlineNote), findsNothing);
  });

  testWidgets('offline with no full fetch stored: one muted line', (
    tester,
  ) async {
    await pump(tester, _short, DetailFetch.offline);
    expect(find.text(CardDetails.offlineNote), findsOneWidget);
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('with nothing saved yet the card\'s name heads it', (
    tester,
  ) async {
    await pump(tester, null, DetailFetch.running);
    expect(find.text('Card name'), findsOneWidget);
  });
}
