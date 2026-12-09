import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/title_language.dart';
import 'package:konsou/search/title_tree.dart';

void main() {
  test('a found title gives its type and year, or its whole date', () {
    QuickRow found(Map<String, dynamic> page) => quickRowFromPage({
      'id': 1,
      'title': 'x',
      ...page,
    }, TitleLanguage.romaji);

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
    final row = quickRowFromEntry(entry);
    expect(row.line, 'TV · 2023');
  });

  group('the cost of a keystroke', () {
    final random = Random(7);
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
    List<String> titles(int count) => [
      for (var i = 0; i < count; i++)
        [
          for (var w = 0; w < 2 + random.nextInt(4); w++)
            pool[random.nextInt(pool.length)],
          '$i',
        ].join(' '),
    ];

    test('rows are ranked when the results change, not when they are read', () {
      final rows = [
        for (final name in ['Alpha', 'Beta', 'Alpine'])
          QuickRow(name: name, line: '', entryId: name),
      ];
      final state = const QuickState().copyWith(query: 'al', mine: rows);
      expect(identical(state.rows, state.rows), isTrue);
      expect(identical(state.copyWith(focus: 1).rows, state.rows), isTrue);
      expect([for (final r in state.rows) r.name], ['Alpha', 'Alpine', 'Beta']);
    });

    test('the first rows alone are the first rows of the full ranking', () {
      final rows = [
        for (final name in titles(600))
          QuickRow(
            name: name,
            line: '',
            entryId: random.nextBool() ? name : null,
            malId: 1,
          ),
      ];
      for (final query in ['a', 'on', 'one pi', 'the', 'xyz']) {
        final full = rankQuickRows(query, rows);
        final top = rankQuickRows(query, rows, limit: quickLimit);
        expect(top, full.take(quickLimit).toList(), reason: query);
      }
    });

    // measured on the 6,499-entry test list in a test run: "a" took about
    // 175 ms to find and rank before, about 19 ms now. The budget is loose
    // on purpose so a slow machine passes, and the old way still fails it;
    // 2x and 3x the list is the size manga will bring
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
            lessThan(150),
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
