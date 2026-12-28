import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/where_you_are.dart';

import '../../support/library_rows.dart';
import '../../support/watching_rows.dart';

void main() {
  final now = DateTime.now();

  LibraryRow finished({
    EntryStatus status = EntryStatus.onHold,
    int watched = 6,
  }) => buildRow(
    'a',
    malId: 1,
    status: status,
    episodes: 24,
    episodesWatched: watched,
    airingStatus: 'finished_airing',
    mediaType: 'tv',
  );

  LibraryRow coming(String? startDate) => buildRow(
    'a',
    malId: 1,
    status: EntryStatus.planned,
    isNotAired: true,
    airingStatus: 'not_yet_aired',
    startDate: startDate,
  );

  test('a title on the air says how far behind and when the next comes', () {
    final row = buildAiringRow(
      'a',
      malId: 1,
      aired: 7,
      watched: 5,
      ago: const Duration(days: 4, hours: 20, minutes: 30),
    );
    expect(describeWhereYouAre(row, now), (
      lead: '2 behind',
      next: 'Episode 8 in 2 d 3 h',
    ));
  });

  test('a title you are up to date with says only when the next comes', () {
    final row = buildAiringRow(
      'a',
      malId: 1,
      aired: 7,
      watched: 7,
      ago: const Duration(days: 4, hours: 20, minutes: 30),
    );
    expect(describeWhereYouAre(row, now), (
      lead: null,
      next: 'Episode 8 in 2 d 3 h',
    ));
  });

  test('one that is over says how many are left, then that it is done', () {
    expect(describeWhereYouAre(finished(), now), (
      lead: null,
      next: '18 to go',
    ));
    expect(describeWhereYouAre(finished(watched: 24), now).lead, 'All watched');
    final done = finished(status: EntryStatus.completed);
    expect(describeWhereYouAre(done, now), (lead: 'All watched', next: null));
  });

  test('one that has not begun says when it starts, if anyone knows', () {
    expect(
      describeWhereYouAre(coming('2099-01-09'), now).next,
      'Starts 9 Jan 2099',
    );
    expect(describeWhereYouAre(coming(null), now).next, 'No date yet');
  });

  test('one off the list says how to add it, one with no page nothing', () {
    expect(
      describeWhereYouAre(finished(), now, listed: false).next,
      'Pick a status to add it',
    );
    expect(describeWhereYouAre(buildRow('a', episodes: 12), now), (
      lead: null,
      next: null,
    ));
  });
}
