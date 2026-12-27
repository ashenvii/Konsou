import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/discover/shelf.dart';
import 'package:konsou/library/quick_search.dart';

import '../support/discover_rows.dart';

void main() {
  final rows = buildDiscoverRows(3);
  final row = rows.first;

  String say(int? score, String? users) => formatReason(
    AfterShelf(
      rows,
      liked: buildLikedEntry('a', 'Mushishi', score: score),
      users: {row.malId!: ?users},
    ),
    row,
    likedName: 'Mushishi',
  );

  test('a recommended title says how many people and what the user gave', () {
    expect(
      say(9, '96 users'),
      '96 users recommend this after Mushishi, which you gave a 9.',
    );
    expect(
      say(8, '1 user'),
      '1 user recommends this after Mushishi, which you gave an 8.',
    );
    expect(say(null, null), 'Recommended after Mushishi, which you finished.');
  });

  test('a studio title names the studio the user rates high', () {
    expect(
      formatReason(StudioShelf(rows, studios: const {'Bones'}), row),
      'By Bones, whose titles you rate high.',
    );
  });

  test('a popular title says how many have it', () {
    expect(
      formatReason(PopularShelf(rows), row),
      '3,456,789 people on MyAnimeList have it on their list.',
    );
    expect(
      formatReason(
        PopularShelf(rows),
        const QuickRow(malId: 1, name: 'A', line: ''),
      ),
      'One of the most watched on MyAnimeList.',
    );
  });
}
