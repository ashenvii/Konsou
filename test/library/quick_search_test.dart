import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/title_language.dart';
import 'package:konsou/search/title_tree.dart';

void main() {
  // a MAL search answer of title 1 with [page]'s fields
  QuickRow found(Map<String, dynamic> page) => buildQuickRowFromPage({
    'id': 1,
    'title': 'x',
    ...page,
  }, TitleLanguage.romaji);

  test('a found title gives its type and year, or its whole date', () {
    expect(
      found({'media_type': 'tv', 'start_date': '2019-01-12'}).line,
      'TV · 2019',
    );
    expect(
      found({
        'media_type': 'movie',
        'start_date': '2027-01-12',
        'status': 'not_yet_aired',
      }).line,
      'Movie · 12 Jan 2027',
    );
  });

  test('a found title keeps the address of its cover', () {
    expect(
      found({
        'main_picture': {
          'medium': 'https://x/m.jpg',
          'large': 'https://x/l.jpg',
        },
      }).pictureUrl,
      'https://x/m.jpg',
    );
    expect(
      found({
        'main_picture': {'large': 'https://x/l.jpg'},
      }).pictureUrl,
      'https://x/l.jpg',
    );
    expect(found({}).pictureUrl, isNull);
  });

  test('a found title brings MAL\'s score to its panel row', () {
    final row = buildQuickRowFromPage({
      'id': 1,
      'title': 'x',
      'mean': 8.5,
    }, TitleLanguage.romaji);
    final noScore = buildQuickRowFromPage({
      'id': 2,
      'title': 'y',
    }, TitleLanguage.romaji);

    expect(buildPanelRow(row).current.malScore, 8.5);
    expect(buildPanelRow(row.withKey('m1')).current.malScore, 8.5);
    expect(buildPanelRow(noScore).current.malScore, isNull);
  });

  test('a title on the list gives its type and year', () {
    const entry = LibraryEntry(
      entryId: 'e1',
      name: 'Frieren',
      status: EntryStatus.watching,
      episodesWatched: 3,
      addedAt: 1,
      changedAt: 1,
      malId: 52991,
      hasDetails: true,
      mediaType: 'tv',
      startDate: '2023-09-29',
    );
    final row = buildQuickRowFromEntry(entry);
    expect(row.line, 'TV · 2023');
  });

  group('the cost of a keystroke', () {
    const pool = [
      'one',
      'piece',
      'naruto',
      'attack',
      'on',
      'titan',
      'cat',
      'dragon',
      'ball',
      'hero',
      'academia',
      'night',
      'sword',
      'art',
      'online',
      'love',
      'is',
      'war',
      'the',
      'a',
      'of',
      'girl',
      'boy',
      'world',
      'end',
      'black',
      'clover',
      'blue',
      'lock',
      'time',
      'slime',
      'reincarnated',
      'as',
      'an',
    ];
    List<String> titles(int count) {
      final random = Random(7);
      return [
        for (var i = 0; i < count; i++)
          [
            for (var w = 0; w < 2 + random.nextInt(4); w++)
              pool[random.nextInt(pool.length)],
            '$i',
          ].join(' '),
      ];
    }

    QuickRow found(String name, {String? entryId, int? malId}) =>
        QuickRow(name: name, line: '', entryId: entryId, malId: malId);

    test('a late answer keeps the highlight on the title it was on', () {
      final mine = [found('Bleach', entryId: 'b')];
      final online = [found('Bleach Recap', malId: 2)];
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: mine,
        online: online,
        focus: 1,
      );
      expect(state.rows[state.focus].name, 'Bleach Recap');
      // a better match arrives above the highlighted row
      state = state.copyWith(online: [found('Bleach R', malId: 3), ...online]);
      expect(
        [for (final row in state.rows) row.name],
        ['Bleach', 'Bleach R', 'Bleach Recap'],
      );
      expect(state.rows[state.focus].name, 'Bleach Recap');
    });

    test('a title added from the online rows keeps the highlight', () {
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: [found('Bleach', entryId: 'b')],
        online: [found('Bleach Recap', malId: 2)],
        focus: 1,
      );
      expect(state.rows[state.focus].name, 'Bleach Recap');
      // ticked: an entry now with a new key, and a shorter title above it
      state = state.copyWith(
        mine: [
          found('Bleach', entryId: 'b'),
          found('Bleach Recap', entryId: 'r', malId: 2),
        ],
        online: [found('Bleach 2', malId: 5)],
      );
      expect(
        [for (final row in state.rows) row.name],
        ['Bleach', 'Bleach 2', 'Bleach Recap'],
      );
      expect(state.rows[state.focus].name, 'Bleach Recap');
    });

    test('two entries on one MAL page keep the highlight on its own row', () {
      final first = found('Bleach', entryId: 'a', malId: 269);
      final second = found('Bleach x', entryId: 'b', malId: 269);
      final third = found('Bleach zz', entryId: 'c');
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: [first, second, third],
        focus: 1,
      );
      state = state.copyWith(online: [found('Bleach y', malId: 1)]);
      expect(state.rows[state.focus].name, 'Bleach x');
    });

    test('without words typed an edit leaves the highlight where it was', () {
      final recent = [for (var i = 0; i < 4; i++) found('R$i', entryId: 'r$i')];
      var state = QuickState(recent: recent, focus: 2);
      state = state.copyWith(online: const []);
      expect(state.focus, 2);
    });

    test('fewer recent rows leave the highlight on a row that is there', () {
      final recent = [for (var i = 0; i < 4; i++) found('R$i', entryId: 'r$i')];
      var state = QuickState(recent: recent, focus: 3);
      state = state.copyWith(recent: recent.take(2).toList());
      expect(state.focus, 1);
    });

    test('the top row stays the highlighted one when it changes', () {
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: [found('Bleach Recap', entryId: 'r')],
      );
      expect(state.focus, 0);
      state = state.copyWith(online: [found('Bleach', malId: 3)]);
      expect(state.focus, 0);
      expect(state.rows.first.name, 'Bleach');
    });

    test('a highlighted row that leaves keeps a row under the highlight', () {
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: [
          found('Bleach', entryId: 'b'),
          found('Bleach 2', entryId: 'c'),
        ],
        focus: 1,
      );
      state = state.copyWith(mine: [found('Bleach', entryId: 'b')]);
      expect(state.focus, 0);
    });

    test('a hidden row is left out and the highlight stays on a row shown', () {
      final recent = [for (var i = 0; i < 3; i++) found('R$i', entryId: 'r$i')];
      var state = QuickState(recent: recent, focus: 2);
      state = state.copyWith(hidden: {'r1'});
      expect([for (final row in state.rows) row.name], ['R0', 'R2']);
      expect(state.focus, 1);
    });

    test('a row hidden or back above the highlight leaves it on its row', () {
      final recent = [for (var i = 0; i < 4; i++) found('R$i', entryId: 'r$i')];
      var state = QuickState(recent: recent, focus: 2);
      state = state.copyWith(hidden: {'r0'});
      expect(state.rows[state.focus].name, 'R2');
      state = state.copyWith(hidden: const {});
      expect(state.rows[state.focus].name, 'R2');
    });

    test('a highlighted row hidden with one above it hands the highlight to '
        'the row after it', () {
      final recent = [for (var i = 0; i < 5; i++) found('R$i', entryId: 'r$i')];
      var state = QuickState(recent: recent, focus: 2);
      state = state.copyWith(hidden: {'r0', 'r2'});
      expect(state.rows[state.focus].name, 'R3');
    });

    test('a new answer keeps the highlight on its title past a hidden row', () {
      var state = const QuickState().copyWith(
        query: 'bleach',
        mine: [
          found('Bleach', entryId: 'a'),
          found('Bleach 2', entryId: 'b'),
          found('Bleach 33', entryId: 'c'),
        ],
        hidden: {'a'},
        focus: 1,
      );
      expect(state.rows[state.focus].name, 'Bleach 33');
      state = state.copyWith(online: [found('Bleach 4444', malId: 9)]);
      expect(state.rows[state.focus].name, 'Bleach 33');
    });

    test('rows are ranked when the results change, not when they are read', () {
      final rows = [
        for (final name in ['Alpha', 'Beta', 'Alpine'])
          QuickRow(name: name, line: '', entryId: name),
      ];
      final state = const QuickState().copyWith(query: 'al', mine: rows);
      expect(identical(state.rows, state.rows), isTrue);
      expect(identical(state.copyWith(focus: 1).rows, state.rows), isTrue);
      expect(
        [for (final row in state.rows) row.name],
        ['Alpha', 'Alpine', 'Beta'],
      );
    });

    // the old ranking took 155, 277 and 444 ms for "a" at these sizes
    for (final count in [6500, 13000, 20000]) {
      test('a short query on $count titles stays under the budget', () {
        final names = titles(count);
        final tree = TitleTree<int>();
        for (final (i, name) in names.indexed) {
          tree.add(i, [name], own: true);
        }
        for (final query in ['a', 'o', 'on', 'one', 'one pi']) {
          final watch = Stopwatch()..start();
          final hits = tree.find(query);
          final rows = [
            for (final hit in hits)
              QuickRow(name: names[hit.key], line: '', entryId: '${hit.key}'),
          ];
          final state = const QuickState().copyWith(query: query, mine: rows);
          expect(state.rows.length, lessThanOrEqualTo(quickLimit));
          expect(
            watch.elapsedMilliseconds,
            lessThan(200),
            reason: '"$query" took ${watch.elapsedMilliseconds} ms',
          );
        }
      });
    }
  });

  group('rankQuickRows', () {
    QuickRow row(String name, {String? entryId}) => QuickRow(
      name: name,
      line: '',
      entryId: entryId,
      malId: entryId == null ? 1 : null,
    );

    List<String> names(String query, List<QuickRow> rows) => [
      for (final row in rankQuickRows(query, rows)) row.name,
    ];

    test(
      'a title that starts with the words beats a longer one on the list',
      () {
        expect(
          names('friend', [
            row('Friend of Friends Tale', entryId: 'a'),
            row('Friend Game'),
          ]),
          ['Friend Game', 'Friend of Friends Tale'],
        );
      },
    );

    test(
      'a loose match never beats a title whose words start with the typed ones',
      () {
        expect(
          names('a cat', [
            row('Beast Tamer'),
            row('Always a Catch!'),
            row('My Roommate is a Cat'),
          ]),
          ['Always a Catch!', 'My Roommate is a Cat', 'Beast Tamer'],
        );
      },
    );

    test('the whole title comes first, then those that start with it', () {
      expect(
        names('one piece', [
          row('One Piece Film Red'),
          row('The One Piece'),
          row('One Piece'),
        ]),
        ['One Piece', 'One Piece Film Red', 'The One Piece'],
      );
    });

    test('a title on the list only wins a tie', () {
      expect(names('fire', [row('Fire Bird'), row('Fire Fox', entryId: 'a')]), [
        'Fire Fox',
        'Fire Bird',
      ]);
      // a shorter title off the list still comes first
      expect(names('fire', [row('Fire Fox', entryId: 'a'), row('Fire')]), [
        'Fire',
        'Fire Fox',
      ]);
    });

    test('rows that tie on everything keep their order', () {
      expect(names('ab', [row('Abx'), row('Aby'), row('Abz')]), [
        'Abx',
        'Aby',
        'Abz',
      ]);
    });
  });
}
