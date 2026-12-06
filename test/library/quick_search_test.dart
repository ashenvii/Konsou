import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/title_language.dart';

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
