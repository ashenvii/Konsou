import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/discover/liked_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';

LibraryEntry _entry(
  int malId, {
  int? score,
  EntryStatus status = EntryStatus.completed,
  int changedAt = 0,
  int? franchise,
}) => LibraryEntry(
  entryId: 'e$malId',
  name: 'Title $malId',
  status: status,
  episodesWatched: 0,
  addedAt: 0,
  changedAt: changedAt,
  malId: malId,
  franchiseId: franchise,
  score: score,
);

void main() {
  final day = DateTime(2026, 12, 27);
  List<int> order(List<LibraryEntry> entries, [DateTime? on]) => [
    for (final entry in orderLiked(entries, on ?? day)) entry.malId!,
  ];

  test('goes by scores of 8 and more, whatever the status', () {
    expect(
      order([
        _entry(1, score: 7),
        _entry(2, score: 8, status: EntryStatus.watching),
        _entry(3),
      ]),
      [2],
    );
  });

  test('with no high score, by what was finished without one', () {
    expect(
      order([
        _entry(1, score: 4),
        _entry(2),
        _entry(3, status: EntryStatus.planned),
      ]),
      [2],
    );
  });

  test('a franchise counts once, by the season changed last', () {
    expect(
      order([
        _entry(1, score: 9, changedAt: 1, franchise: 50),
        _entry(2, score: 8, changedAt: 2, franchise: 50),
      ]),
      [2],
    );
  });

  test('the one changed last leads, and the rest take turns by day', () {
    final entries = [
      for (var i = 1; i <= 4; i++) _entry(i, score: 9, changedAt: i),
    ];
    final today = order(entries);
    final tomorrow = order(entries, DateTime(2026, 12, 28));
    expect(today.first, 4);
    expect(tomorrow.first, 4);
    expect(today, unorderedEquals([1, 2, 3, 4]));
    expect(tomorrow[1], today[2]);
    // the same day gives the same order, at any hour
    expect(order(entries, DateTime(2026, 12, 27, 23)), today);
  });

  test('an empty list has nothing to go by', () => expect(order([]), isEmpty));
}
