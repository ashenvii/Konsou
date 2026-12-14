import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/info_labels.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/row_labels.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/overview_part.dart';

import '../../support/pump_widget.dart';

void main() {
  test("the facts run in MAL's order and leave out what it did not give", () {
    final rows = listFacts(sampleDetails);
    final labels = rows.map((r) => r.$1).toList();
    expect(labels.first, 'Type');
    expect(labels.indexOf('Episodes'), lessThan(labels.indexOf('Aired')));
    expect(labels.indexOf('Aired'), lessThan(labels.indexOf('Studios')));
    expect(labels, contains('Status'));
    // the genres are tags, not a row
    expect(labels, isNot(contains('Genres')));
    expect(
      listFacts(
        const TitleDetails(malId: 1, name: 'A', isFull: true, fetchedAt: 0),
      ),
      isEmpty,
    );
    expect(labels, contains('Broadcast'));
    expect(
      rows.firstWhere((r) => r.$1 == 'Broadcast').$2,
      'Fridays at 23:00 JST',
    );
    expect(formatMalDate('2023'), '2023');
    expect(formatMalDate('2023-09'), 'Sep 2023');
    expect(formatMalDate(null), isNull);
  });

  testWidgets(
    'the action row runs status, more, the count with minus and plus, score',
    (tester) async {
      await pumpWidget(
        tester,
        SizedBox(
          width: 900,
          child: EntryControls(
            statusEntries: const [],
            status: EntryStatus.watching,
            watched: 4,
            total: 12,
            onMinus: (_) {},
            onPlus: (_) {},
            more: const SizedBox(key: Key('more'), width: 36, height: 36),
            score: const SizedBox(key: Key('score'), width: 60, height: 36),
          ),
        ),
      );
      final status = tester.getRect(find.text('Watching'));
      final more = tester.getRect(find.byKey(const Key('more')));
      final count = tester.getRect(find.text('Episode'));
      final minus = tester.getRect(find.bySemanticsLabel('One episode less'));
      final plus = tester.getRect(find.bySemanticsLabel('One episode more'));
      final score = tester.getRect(find.byKey(const Key('score')));
      expect(more.left, greaterThan(status.right));
      expect(count.left, greaterThan(more.right));
      expect(minus.left, greaterThan(count.right));
      expect(plus.left - minus.right, closeTo(Tokens.space1, 1));
      expect(score.left, greaterThan(plus.right));
      // one row, centred on one line
      expect(score.center.dy, closeTo(minus.center.dy, 1));
    },
  );

  testWidgets(
    'the bar is one plate and every key in it is the control height',
    (tester) async {
      await pumpWidget(
        tester,
        SizedBox(
          width: 900,
          child: EntryControls(
            statusEntries: const [],
            status: EntryStatus.watching,
            watched: 4,
            total: 12,
            onMinus: (_) {},
            onPlus: (_) {},
            score: const SizedBox(
              key: Key('score'),
              width: 60,
              height: Tokens.controlHeight,
            ),
          ),
        ),
      );
      final plates = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == Tokens.actionPlate,
      );
      expect(plates, findsOneWidget);
      final plate = tester.getRect(plates);
      expect(plate.height, Tokens.controlHeight + 2 * Tokens.space1);
      for (final key in [
        tester.getRect(find.byType(AppButton)),
        tester.getRect(find.bySemanticsLabel('One episode less')),
        tester.getRect(find.bySemanticsLabel('One episode more')),
      ]) {
        expect(key.height, Tokens.controlHeight);
        expect(key.top, closeTo(plate.top + Tokens.space1, 0.5));
      }
    },
  );

  testWidgets('the entry controls show 4 / ? with no total', (tester) async {
    await pumpWidget(
      tester,
      EntryControls(
        statusEntries: const [],
        status: EntryStatus.watching,
        watched: 4,
      ),
    );
    expect(find.bySemanticsLabel('4 of ? episodes'), findsOneWidget);
  });

  testWidgets('the entry controls off the list offer Add to list', (
    tester,
  ) async {
    await pumpWidget(tester, const EntryControls(statusEntries: []));
    expect(find.text('Add to list'), findsOneWidget);
  });

  testWidgets('the date field picks a day and clears it', (tester) async {
    DateTime? value = DateTime(2023, 10, 6);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (context) => Align(
                  alignment: Alignment.topLeft,
                  child: StatefulBuilder(
                    builder: (context, setState) => DateField(
                      value: value,
                      onChanged: (v) => setState(() => value = v),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('6 Oct 2023'), findsOneWidget);
    await tester.tap(find.text('6 Oct 2023'));
    await tester.pump();
    await tester.tap(find.text('15'));
    await tester.pump();
    expect(value, DateTime(2023, 10, 15));
    await tester.tap(find.text('15 Oct 2023'));
    await tester.pump();
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(value, isNull);
  });

  group('the overview', () {
    TitleDetails withText(
      String? synopsis, {
      String? background,
      String? source,
    }) => TitleDetails(
      malId: sampleDetails.malId,
      name: sampleDetails.name,
      isFull: true,
      fetchedAt: 0,
      mediaType: sampleDetails.mediaType,
      genres: sampleDetails.genres,
      synopsis: synopsis,
      background: background,
      source: source,
    );

    Future<void> pumpOverview(
      WidgetTester tester,
      String? synopsis, {
      String? background,
      String? note,
      String? source,
    }) => pumpWidget(
      tester,
      SingleChildScrollView(
        child: OverviewPart(
          details: withText(synopsis, background: background, source: source),
          hidden: false,
          fetching: false,
          note: note,
        ),
      ),
    );

    String words(int count) => List.filled(count, 'word').join(' ');

    testWidgets('a synopsis that fits shows whole, with no More', (
      tester,
    ) async {
      await pumpOverview(tester, words(5));
      expect(find.text('More'), findsNothing);
    });

    testWidgets('a long synopsis is cut to three lines with More', (
      tester,
    ) async {
      await pumpOverview(tester, words(120));
      expect(find.text('More'), findsOneWidget);
      final style = AppText.paragraph(Tokens.inkSoft);
      expect(
        tester.getSize(find.text(words(120))).height,
        lessThan(style.fontSize! * style.height! * 3.5),
      );
      await tester.tap(find.text('More'));
      await tester.pump();
      expect(find.text('Less'), findsOneWidget);
      expect(
        tester.getSize(find.text(words(120))).height,
        greaterThan(style.fontSize! * style.height! * 4),
      );
    });

    testWidgets('the background waits behind More', (tester) async {
      await pumpOverview(tester, words(5), background: 'Made in 2023.');
      expect(find.text('Made in 2023.'), findsNothing);
      await tester.tap(find.text('More'));
      await tester.pump();
      expect(find.text('Made in 2023.'), findsOneWidget);
    });

    testWidgets('the facts are not in it, so a short synopsis has no More', (
      tester,
    ) async {
      await pumpOverview(tester, words(5), source: 'manga');
      expect(find.text('More'), findsNothing);
      expect(find.text('Manga'), findsNothing);
    });

    testWidgets("the user's note shows under the synopsis", (tester) async {
      await pumpOverview(tester, words(5), note: 'Dub next time.');
      expect(find.text('Your note'), findsOneWidget);
      expect(
        tester.getRect(find.text('Dub next time.')).top,
        greaterThan(tester.getRect(find.text(words(5))).bottom),
      );
    });

    testWidgets('no note, no box', (tester) async {
      await pumpOverview(tester, words(5), note: '');
      expect(find.text('Your note'), findsNothing);
    });
  });

  testWidgets('names that do not fit in the jump bar go under More', (
    tester,
  ) async {
    Widget bar(double width, {int active = 0}) => SizedBox(
      width: width,
      child: JumpBar(
        title: 'Frieren',
        labels: const ['Overview', 'Watch order', 'Stats', 'Recommendations'],
        active: active,
        stuck: false,
        onJump: (_) {},
        onBack: () {},
        onTop: () {},
      ),
    );
    await pumpWidget(tester, bar(1200));
    expect(find.text('Recommendations'), findsOneWidget);
    expect(find.text('More'), findsNothing);

    await pumpWidget(tester, bar(520));
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Recommendations'), findsNothing);
    expect(find.text('More'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the More tab has room for the active name it shows', (
    tester,
  ) async {
    const labels = ['Overview', 'Watch order', 'Stats', 'Recommendations'];
    await pumpWidget(
      tester,
      SizedBox(
        width: 520,
        child: JumpBar(
          title: 'Frieren',
          labels: labels,
          active: 3,
          stuck: false,
          onJump: (_) {},
          onBack: () {},
          onTop: () {},
        ),
      ),
    );
    final barBox = tester.getRect(find.byType(JumpBar));
    final shown = tester.getRect(find.text('Recommendations'));
    expect(find.text('More'), findsNothing);
    expect(shown.right, lessThanOrEqualTo(barBox.right));
  });

  testWidgets('on a phone width the stuck bar is two rows, the title over the '
      'names', (tester) async {
    Widget bar({required bool stuck}) => Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 390,
        child: JumpBar(
          title: 'Sousou no Frieren',
          labels: const ['Overview', 'Watch order', 'Stats'],
          active: 0,
          stuck: stuck,
          twoRows: true,
          onJump: (_) {},
          onBack: () {},
          onTop: () {},
          status: const SizedBox(
            width: 120,
            height: 36,
            child: Text('Watching'),
          ),
        ),
      ),
    );
    await pumpWidget(tester, bar(stuck: false));
    expect(tester.getSize(find.byType(JumpBar)).height, JumpBar.height);
    expect(find.text('Sousou no Frieren'), findsNothing);

    await pumpWidget(tester, bar(stuck: true));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(JumpBar)).height, 2 * JumpBar.height);
    Rect at(String text) => tester.getRect(find.text(text));
    expect(at('Sousou no Frieren').bottom, lessThan(at('Overview').top));
    expect(at('Watching').bottom, lessThan(at('Overview').top));
    expect(tester.takeException(), isNull);
  });
}
