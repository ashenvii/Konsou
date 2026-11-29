import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';

LibraryRow row(
  String id,
  String status, {
  String? name,
  int changed = 1,
  int added = 1,
  int? score,
}) => LibraryRow(
  current: LibraryEntry(
    entryId: id,
    name: name ?? id,
    status: EntryStatus.parse(status),
    episodesWatched: 0,
    addedAt: added,
    changedAt: changed,
    score: score,
  ),
  entryIds: [id],
  addedAt: added,
  changedAt: changed,
);

List<String> ids(List<LibraryRow> rows) => [for (final r in rows) r.entryId];

void main() {
  final rows = [
    row('a', 'watching'),
    row('b', 'rewatching'),
    row('c', 'plan_to_watch'),
    row('d', 'completed'),
    row('e', 'on_hold'),
    row('f', 'dropped'),
    row('g', 'not_interested'),
  ];

  test('each tab holds its status, Watching holds Rewatching too', () {
    expect(ids(filterRowsByTab(rows, LibraryTab.watching)), ['a', 'b']);
    expect(ids(filterRowsByTab(rows, LibraryTab.planned)), ['c']);
    expect(ids(filterRowsByTab(rows, LibraryTab.completed)), ['d']);
    expect(ids(filterRowsByTab(rows, LibraryTab.onHold)), ['e']);
    expect(ids(filterRowsByTab(rows, LibraryTab.dropped)), ['f']);
    expect(ids(filterRowsByTab(rows, LibraryTab.notInterested)), ['g']);
  });

  test('All holds everything but Not interested', () {
    expect(ids(filterRowsByTab(rows, LibraryTab.all)), [
      'a',
      'b',
      'c',
      'd',
      'e',
      'f',
    ]);
  });

  test('counts match the tabs', () {
    final counts = countTabs(rows);
    expect(counts[LibraryTab.all], 6);
    expect(counts[LibraryTab.watching], 2);
    expect(counts[LibraryTab.notInterested], 1);
  });

  const nameUp = (by: SortBy.name, descending: false);

  test('recent: last changed first, or oldest first flipped', () {
    final input = [
      row('a', 'watching', changed: 10),
      row('b', 'watching', changed: 30),
      row('c', 'watching', changed: 20),
    ];
    expect(ids(sortRows(input, recentFirst)), ['b', 'c', 'a']);
    expect(ids(sortRows(input, (by: SortBy.recent, descending: false))), [
      'a',
      'c',
      'b',
    ]);
  });

  test('name: A to Z, ignoring case and punctuation', () {
    final sorted = sortRows([
      row('1', 'watching', name: 'Zetsuen'),
      row('2', 'watching', name: 'bleach'),
      row('3', 'watching', name: 'Re:Zero'),
    ], nameUp);
    expect(ids(sorted), ['2', '3', '1']);
  });

  test('name: Z to A flipped', () {
    final rows = [row('b', 'watching'), row('a', 'watching')];
    expect(ids(sortRows(rows, (by: SortBy.name, descending: true))), [
      'b',
      'a',
    ]);
  });

  test('equal rows keep one order however they arrive', () {
    final input = [
      row('a', 'watching', name: 'Same'),
      row('b', 'watching', name: 'Same'),
    ];
    expect(
      ids(sortRows(input.reversed.toList(), recentFirst)),
      ids(sortRows(input, recentFirst)),
    );
  });

  test('a title with no value sorts last both ways, ties A to Z', () {
    final rows = [
      row('c', 'watching', name: 'Charlie'),
      row('a', 'watching', name: 'Alpha', score: 7),
      row('b', 'watching', name: 'Bravo', score: 7),
      row('d', 'watching', name: 'Delta', score: 9),
    ];
    expect(ids(sortRows(rows, (by: SortBy.yourScore, descending: false))), [
      'a',
      'b',
      'd',
      'c',
    ]);
    expect(ids(sortRows(rows, firstOrder(SortBy.yourScore))), [
      'd',
      'a',
      'b',
      'c',
    ]);
  });

  test('Find keeps the rows with a matching entry; null keeps all', () {
    expect(ids(filterRowsByFind(rows, {'b', 'd'})), ['b', 'd']);
    expect(ids(filterRowsByFind(rows, const {})), isEmpty);
    expect(filterRowsByFind(rows, null), rows);
  });

  group('picking a sort', () {
    test('each sort starts in its first order: Name A to Z, the rest down', () {
      expect(firstOrder(SortBy.name), nameUp);
      for (final by in [
        SortBy.recent,
        SortBy.episodes,
        SortBy.malScore,
        SortBy.yourScore,
      ]) {
        expect(firstOrder(by), (by: by, descending: true));
      }
    });

    test('an Ordering chip starts its sort, and flips the one in use', () {
      final mal = nextOrderingSort(recentFirst, SortBy.malScore);
      expect(mal, (by: SortBy.malScore, descending: true));
      final flipped = nextOrderingSort(mal, SortBy.malScore);
      expect(flipped, (by: SortBy.malScore, descending: false));
      expect(nextOrderingSort(flipped, SortBy.malScore), mal);
    });

    test('a caption goes first order, flipped, then off to Recent', () {
      final first = nextCaptionSort(recentFirst, SortBy.episodes);
      expect(first, (by: SortBy.episodes, descending: true));
      final flipped = nextCaptionSort(first, SortBy.episodes);
      expect(flipped, (by: SortBy.episodes, descending: false));
      expect(nextCaptionSort(flipped, SortBy.episodes), recentFirst);
    });

    test('another caption starts again at its first order', () {
      expect(
        nextCaptionSort((by: SortBy.malScore, descending: false), SortBy.name),
        nameUp,
      );
    });

    test('Oldest first from the grid goes off to Recent on a caption', () {
      const oldest = (by: SortBy.recent, descending: false);
      expect(nextCaptionSort(oldest, SortBy.name), nameUp);
    });

    test('the order reads in words', () {
      expect(formatSortOrder(recentFirst), 'Newest first');
      expect(
        formatSortOrder((by: SortBy.recent, descending: false)),
        'Oldest first',
      );
      expect(formatSortOrder(nameUp), 'A to Z');
      expect(formatSortOrder((by: SortBy.name, descending: true)), 'Z to A');
      expect(formatSortOrder(firstOrder(SortBy.episodes)), 'Most first');
      expect(
        formatSortOrder((by: SortBy.episodes, descending: false)),
        'Fewest first',
      );
      expect(formatSortOrder(firstOrder(SortBy.malScore)), 'Highest first');
      expect(
        formatSortOrder((by: SortBy.yourScore, descending: false)),
        'Lowest first',
      );
    });

    test('only Name sorts are lettered', () {
      expect(isLettered(nameUp), isTrue);
      expect(isLettered((by: SortBy.name, descending: true)), isTrue);
      expect(isLettered(recentFirst), isFalse);
    });
  });
}
