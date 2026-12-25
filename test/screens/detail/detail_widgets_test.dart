import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/components/floating_panel.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/info_labels.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/row_labels.dart';
import 'package:konsou/screens/detail/detail_header.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/jump_bar.dart';
import 'package:konsou/screens/detail/overview_part.dart';

import '../../support/pump_widget.dart';
import '../../support/semantics_tree.dart';

void main() {
  test('the facts come in groups, null where MAL gave none', () {
    Map<String, String?> flat(TitleDetails details) => {
      for (final (_, facts) in groupFacts(details))
        for (final (label, value) in facts) label: value,
    };
    expect(groupFacts(sampleDetails).map((group) => group.$1), [
      'Broadcast',
      'Made by',
      'Names',
      'Good to know',
    ]);
    // the genres are tags at the top, not a row
    expect(flat(sampleDetails).keys, isNot(contains('Genres')));
    expect(flat(sampleDetails)['Slot'], 'Fridays at 23:00 JST');
    expect(
      flat(const TitleDetails(malId: 1, name: 'A', isFull: true, fetchedAt: 0))
          .values,
      everyElement(isNull),
    );
    expect(formatMalDate('2023'), '2023');
    expect(formatMalDate('2023-09'), 'Sep 2023');
    expect(formatMalDate(null), isNull);
  });

  test('the top says what a title is in a few words, a film its length', () {
    expect(listTopFacts(sampleDetails), [
      'TV',
      'Fall 2023',
      '28 episodes',
      'Madhouse',
    ]);
    const film = TitleDetails(
      malId: 1,
      name: 'A',
      isFull: true,
      fetchedAt: 0,
      mediaType: 'movie',
      episodes: 1,
      secondsPerEpisode: 6360,
      startDate: '2016-08-26',
    );
    expect(listTopFacts(film), ['Movie', '2016', '1 hr 46 min']);
  });

  test('a clip under a minute says its length in seconds', () {
    List<String> length(int seconds, {int episodes = 1}) => listTopFacts(
      TitleDetails(
        malId: 1,
        name: 'A',
        isFull: true,
        fetchedAt: 0,
        episodes: episodes,
        secondsPerEpisode: seconds,
      ),
    );
    expect(length(15), ['15 sec']);
    expect(length(59), ['59 sec']);
    expect(length(60), ['1 min']);
    expect(length(3600), ['1 hr']);
  });

  // a watching entry at 4 of 12, in a 900 wide row
  Future<void> pumpControls(
    WidgetTester tester, {
    Widget? more,
    required Widget score,
  }) => pumpWidget(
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
        more: more,
        score: score,
      ),
    ),
  );

  testWidgets(
    'the action row runs status, the count with minus and plus, score, more',
    (tester) async {
      await pumpControls(
        tester,
        more: const SizedBox(key: Key('more'), width: 36, height: 36),
        score: const SizedBox(key: Key('score'), width: 60, height: 36),
      );
      final status = tester.getRect(find.text('Watching'));
      final more = tester.getRect(find.byKey(const Key('more')));
      final minus = tester.getRect(find.bySemanticsLabel('One episode less'));
      final plus = tester.getRect(find.bySemanticsLabel('One episode more'));
      final score = tester.getRect(find.byKey(const Key('score')));
      expect(minus.left, greaterThan(status.right));
      expect(plus.left, greaterThan(minus.right));
      expect(score.left, greaterThan(plus.right));
      expect(more.left, greaterThan(score.right));
      // one row, centred on one line
      expect(score.center.dy, closeTo(minus.center.dy, 1));
    },
  );

  testWidgets('every key in the action row is the control height', (
    tester,
  ) async {
    await pumpControls(tester, score: const SizedBox(width: 60, height: 36));
    final keys = [
      tester.getRect(find.byType(AppButton)),
      tester.getRect(find.bySemanticsLabel('One episode less')),
      tester.getRect(find.bySemanticsLabel('One episode more')),
    ];
    for (final key in keys) {
      expect(key.height, Tokens.controlHeight);
      expect(key.top, keys.first.top);
    }
  });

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

  testWidgets('the name is a heading, and one that is cut has a tip', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    const name =
        'A name that runs on for a good while past the end of its line, on and '
        'on, until three lines of it are full and there is still more to come';
    await pumpInOverlay(
      tester,
      const SizedBox(width: 480, child: DetailHeader(name: name)),
    );
    expect(
      tester.getSemantics(find.text(name)),
      isSemantics(label: name, isHeader: true),
    );
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(tester.getCenter(find.text(name)));
    await tester.pump(Tokens.tipDelay);
    await tester.pumpAndSettle();
    expect(find.text(name), findsNWidgets(2));
    handle.dispose();
  });

  testWidgets('the calendar keeps its size with a mouse', (tester) async {
    await pumpInOverlay(
      tester,
      DateField(value: DateTime(2023, 10, 6), onChanged: (_) {}),
    );
    await tester.tap(find.byType(DateField));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.bySemanticsLabel('6 Oct 2023').last),
      const Size.square(Tokens.controlHeight),
    );
    expect(
      tester.getSize(find.byType(FloatingPanel)).width,
      7 * Tokens.controlHeight + 2 * Tokens.space2,
    );
  });

  testWidgets('the date field picks a day and clears it', (tester) async {
    DateTime? value = DateTime(2023, 10, 6);
    await pumpInOverlay(
      tester,
      StatefulBuilder(
        builder: (context, setState) => DateField(
          value: value,
          onChanged: (v) => setState(() => value = v),
        ),
      ),
    );
    expect(find.text('6 Oct 2023'), findsOneWidget);
    await tester.tap(find.text('6 Oct 2023'));
    await tester.pump();
    await tester.tap(find.text('15'));
    await tester.pump();
    // noon, so a move between time zones keeps the day
    expect(value, DateTime(2023, 10, 15, 12));
    await tester.tap(find.text('15 Oct 2023'));
    await tester.pump();
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(value, isNull);
  });

  testWidgets('today can be picked in the morning', (tester) async {
    final now = DateTime.now();
    final morning = DateTime(now.year, now.month, now.day, 0, 1);
    DateTime? value;
    await pumpInOverlay(
      tester,
      DateField(value: null, latest: morning, onChanged: (v) => value = v),
    );
    await tester.tap(find.byType(DateField));
    await tester.pump();
    await tester.tap(find.text('${now.day}'));
    expect(value, DateTime(now.year, now.month, now.day, 12));
  });

  testWidgets('picking the day already set keeps its saved time', (
    tester,
  ) async {
    final saved = DateTime(2023, 10, 6, 21, 30);
    DateTime? value;
    await pumpInOverlay(
      tester,
      DateField(value: saved, onChanged: (v) => value = v),
    );
    await tester.tap(find.byType(DateField));
    await tester.pump();
    await tester.tap(find.text('6'));
    expect(value, saved);
  });

  testWidgets('the calendar keeps its height from month to month', (
    tester,
  ) async {
    await pumpInOverlay(
      tester,
      DateField(value: DateTime(2021, 8, 6), onChanged: (_) {}),
    );
    await tester.tap(find.byType(DateField));
    await tester.pumpAndSettle();
    // from August 2021, over six weeks, back to February, which takes four
    final heights = <double>{};
    for (var month = 8; month >= 2; month--) {
      heights.add(tester.getRect(find.text('Clear')).top);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await tester.pumpAndSettle();
    }
    expect(heights, hasLength(1));
  });

  testWidgets('a day in the calendar says its date once', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInOverlay(
      tester,
      DateField(value: DateTime(2023, 10, 6), onChanged: (_) {}),
    );
    await tester.tap(find.text('6 Oct 2023'));
    await tester.pump();
    final day = listNodes(tester)
        .singleWhere((n) => n.label.contains('15 Oct 2023'));
    expect(day.label, '15 Oct 2023');
    handle.dispose();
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

    testWidgets('a long synopsis shows whole, the background under it', (
      tester,
    ) async {
      await pumpOverview(tester, words(220), background: 'Made in 2023.');
      final text = tester.getRect(find.text(words(220)));
      final style = AppText.prose(Tokens.inkSoft);
      expect(text.height, greaterThan(style.fontSize! * style.height! * 8));
      expect(text.width, lessThanOrEqualTo(Tokens.detailTextWidth));
      expect(
        tester.getRect(find.text('Made in 2023.')).top,
        greaterThan(text.bottom),
      );
      expect(find.text('More'), findsNothing);
    });

    testWidgets('paragraphs stand a step apart, with no empty line', (
      tester,
    ) async {
      await pumpOverview(tester, 'One.\n\nTwo.');
      expect(
        tester.getRect(find.text('Two.')).top -
            tester.getRect(find.text('One.')).bottom,
        Tokens.space3,
      );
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
