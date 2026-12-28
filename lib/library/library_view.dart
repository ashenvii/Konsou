import '../search/title_words.dart';
import 'entry_status.dart';
import 'library_row.dart';

/// The Library's status tabs.
enum LibraryTab { all, watching, planned, completed, onHold, dropped }

/// A tab's name.
String formatLibraryTab(LibraryTab tab) => switch (tab) {
  LibraryTab.all => 'All',
  LibraryTab.watching => 'Watching',
  LibraryTab.planned => 'Planned',
  LibraryTab.completed => 'Completed',
  LibraryTab.onHold => 'On hold',
  LibraryTab.dropped => 'Dropped',
};

bool _isInTab(LibraryRow row, LibraryTab tab) => switch (tab) {
  LibraryTab.all => true,
  LibraryTab.watching => row.status.isWatching,
  LibraryTab.planned => row.status == EntryStatus.planned,
  LibraryTab.completed => row.status == EntryStatus.completed,
  LibraryTab.onHold => row.status == EntryStatus.onHold,
  LibraryTab.dropped => row.status == EntryStatus.dropped,
};

/// Rows in a tab, plus any kept in view.
List<LibraryRow> filterRowsByTab(
  List<LibraryRow> rows,
  LibraryTab tab, {
  Set<String> keep = const {},
}) => [
  for (final row in rows)
    if (_isInTab(row, tab) || keep.contains(row.entryId)) row,
];

/// Rows Find matches, or every row when Find is empty.
List<LibraryRow> filterRowsByFind(List<LibraryRow> rows, Set<String>? matches) {
  if (matches == null) return rows;
  return [
    for (final row in rows)
      if (row.entryIds.any(matches.contains)) row,
  ];
}

/// How many rows each tab has.
Map<LibraryTab, int> countTabs(List<LibraryRow> rows) => {
  for (final tab in LibraryTab.values) tab: filterRowsByTab(rows, tab).length,
};

// folding is the slow part of a sort that runs every rebuild, so keep it
final _foldedTitles = <String, String>{};

/// A title as sorting and the letter headings read it.
String foldTitle(String name) =>
    _foldedTitles[name] ??= foldWords(name).join(' ');

/// What the Library sorts by.
enum SortBy { recent, name, episodes, malScore, yourScore }

/// A status's sort, shared by the Sort key and the list's column captions.
typedef LibrarySort = ({SortBy by, bool descending});

/// The sort a new Library starts on: Recent, newest first.
const recentFirst = (by: SortBy.recent, descending: true);

/// The sort of [tab] among those picked: one never sorted by itself goes by
/// All's.
LibrarySort findSort(Map<LibraryTab, LibrarySort> sorts, LibraryTab tab) =>
    sorts[tab] ?? sorts[LibraryTab.all] ?? recentFirst;

/// The order a sort starts in when picked: A to Z for Name, newest, most or
/// highest first for the rest.
LibrarySort getFirstOrder(SortBy by) => (by: by, descending: by != SortBy.name);

/// What a row of the Sort key's menu and a click on a list caption do: the
/// sort already on flips its order, any other starts in its first order.
/// Only the Sort key goes back to Recent.
LibrarySort getNextSort(LibrarySort current, SortBy by) => current.by == by
    ? (by: by, descending: !current.descending)
    : getFirstOrder(by);

/// Name sorts keep the rows under a heading for each letter.
bool isLettered(LibrarySort sort) => sort.by == SortBy.name;

/// A sort's name, as the Sort key reads.
String formatSortBy(SortBy by) => switch (by) {
  SortBy.recent => 'Recent',
  SortBy.name => 'Name',
  SortBy.episodes => 'Episodes',
  SortBy.malScore => 'MAL score',
  SortBy.yourScore => 'Your score',
};

/// The two orders [by] runs in, in words: its first order, then flipped.
(String, String) formatSortOrders(SortBy by) => switch (by) {
  SortBy.recent => ('Newest first', 'Oldest first'),
  SortBy.name => ('A to Z', 'Z to A'),
  SortBy.episodes => ('Most first', 'Fewest first'),
  SortBy.malScore || SortBy.yourScore => ('Highest first', 'Lowest first'),
};

/// The order a sort runs in, in words: "Newest first", "A to Z".
String formatSortOrder(LibrarySort sort) {
  final (first, flipped) = formatSortOrders(sort.by);
  return sort == getFirstOrder(sort.by) ? first : flipped;
}

/// [rows] in [sort]'s order. A title with no value (no MAL score, not
/// scored) goes last either way; ties go A to Z.
List<LibraryRow> sortRows(List<LibraryRow> rows, LibrarySort sort) {
  int byTitle(LibraryRow first, LibraryRow second) {
    final byName = foldTitle(first.name).compareTo(foldTitle(second.name));
    return byName != 0 ? byName : first.entryId.compareTo(second.entryId);
  }

  num? valueOf(LibraryRow row) => switch (sort.by) {
    SortBy.recent => row.changedAt,
    SortBy.name => null,
    SortBy.episodes => row.episodesWatched,
    SortBy.malScore => row.malScore,
    SortBy.yourScore => row.score,
  };

  int compare(LibraryRow first, LibraryRow second) {
    if (sort.by == SortBy.name) {
      final byName = byTitle(first, second);
      return sort.descending ? -byName : byName;
    }
    final a = valueOf(first);
    final b = valueOf(second);
    if (a == null || b == null) {
      if (a == b) return byTitle(first, second);
      return a == null ? 1 : -1;
    }
    final byValue = sort.descending ? b.compareTo(a) : a.compareTo(b);
    return byValue != 0 ? byValue : byTitle(first, second);
  }

  return [...rows]..sort(compare);
}

/// The Library's views: covers on a wall, wide cards with the cover beside
/// the facts, or rows.
enum LibraryLayout {
  grid('Cards'),
  wide('Wide'),
  list('List');

  const LibraryLayout(this.label);

  /// The word Display shows.
  final String label;

  /// Cards of either shape, not rows.
  bool get isGrid => this != list;

  /// The view V goes to from this one.
  LibraryLayout get next => values[(index + 1) % values.length];
}
