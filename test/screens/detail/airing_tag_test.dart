import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/lamp.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/library/aired_episodes.dart';
import 'package:konsou/screens/detail/airing_tag.dart';
import 'package:konsou/screens/detail/detail_header.dart';

import '../../support/pump_widget.dart';

void main() {
  TitleDetails title({
    String airing = 'currently_airing',
    String? time = '23:00',
  }) => TitleDetails(
    malId: 1,
    name: 'A Title On The Air',
    isFull: true,
    fetchedAt: 0,
    mediaType: 'tv',
    airingStatus: airing,
    startDate: '2026-10-02',
    broadcastTime: time,
    episodes: 12,
  );

  test('the words: episodes out, then today, tomorrow or a count of days', () {
    expect(AiringTag.describe(aired: 8, daysToNext: 0), 'EP 8 · NEXT TODAY');
    expect(AiringTag.describe(aired: 8, daysToNext: 1), 'EP 8 · NEXT TOMORROW');
    expect(
      AiringTag.describe(aired: 8, daysToNext: 3),
      'EP 8 · NEXT IN 3 DAYS',
    );
    expect(AiringTag.describe(aired: 8), 'EP 8');
    expect(AiringTag.describe(daysToNext: 3), 'NEXT IN 3 DAYS');
    expect(AiringTag.describe(aired: 0, daysToNext: 2), 'NEXT IN 2 DAYS');
    expect(AiringTag.describe(), isNull);
  });

  test('shortened, NEXT goes first, then the episodes', () {
    expect(AiringTag.describeAll(aired: 8, daysToNext: 6), [
      'EP 8 · NEXT IN 6 DAYS',
      'EP 8 · IN 6 DAYS',
      'IN 6 DAYS',
    ]);
    expect(AiringTag.describeAll(aired: 8, daysToNext: 0), [
      'EP 8 · NEXT TODAY',
      'EP 8 · TODAY',
      'TODAY',
    ]);
    expect(AiringTag.describeAll(daysToNext: 1), ['NEXT TOMORROW', 'TOMORROW']);
    expect(AiringTag.describeAll(aired: 8), ['EP 8']);
    expect(AiringTag.describeAll(), isEmpty);
  });

  testWidgets('a narrow tag takes the longest line that fits', (tester) async {
    Future<void> at(double width) => pumpWidget(
      tester,
      SizedBox(
        width: width,
        child: AiringTag(
          rest: 'EP 8 · NEXT IN 6 DAYS',
          shorter: const ['EP 8 · IN 6 DAYS', 'IN 6 DAYS'],
        ),
      ),
    );
    await at(400);
    expect(find.text(' · EP 8 · NEXT IN 6 DAYS'), findsOneWidget);
    // the test font is as wide as it is tall, so these are its widths
    await at(340);
    expect(find.text(' · EP 8 · IN 6 DAYS'), findsOneWidget);
    await at(260);
    expect(find.text(' · IN 6 DAYS'), findsOneWidget);
  });

  test('a title on the air has a tag, any other none', () {
    // episode 7 came out on 13 November, 8 is on the 20th, 14:00 UTC
    final now = DateTime.utc(2026, 11, 14);
    final days = countDaysUntil(DateTime.utc(2026, 11, 20, 14), now);
    expect(AiringTag.of(title(), now)?.rest, 'EP 7 · NEXT IN $days DAYS');
    expect(AiringTag.of(title(airing: 'finished_airing'), now), isNull);
    expect(AiringTag.of(title(airing: 'not_yet_aired'), now), isNull);
  });

  test('with no broadcast time the next one cannot be told', () {
    expect(
      AiringTag.of(title(time: null), DateTime.utc(2026, 11, 14))?.rest,
      'EP 7',
    );
  });

  testWidgets('a pulsing live lamp, AIRING in ink, the rest soft, on the '
      'live wash', (tester) async {
    await pumpWidget(tester, const AiringTag(rest: 'EP 8 · NEXT IN 3 DAYS'));
    final lamp = tester.widget<Lamp>(find.byType(Lamp));
    expect(lamp.lit, Tokens.live);
    expect(lamp.pulse, isTrue);
    expect(tester.widget<Text>(find.text('AIRING')).style?.color, Tokens.ink);
    expect(
      tester.widget<Text>(find.text(' · EP 8 · NEXT IN 3 DAYS')).style?.color,
      Tokens.inkSoft,
    );
    expect(
      tester.widget<Container>(find.byType(Container)).color,
      Tokens.liveWash,
    );
  });

  testWidgets('the tag sits over the title', (tester) async {
    await pumpWidget(
      tester,
      const SizedBox(
        width: 600,
        child: DetailHeader(
          name: 'A Title On The Air',
          tag: AiringTag(rest: 'EP 8'),
        ),
      ),
    );
    expect(
      tester.getRect(find.byType(AiringTag)).bottom,
      lessThan(tester.getRect(find.text('A Title On The Air')).top),
    );
  });
}
