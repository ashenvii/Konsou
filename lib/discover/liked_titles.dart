import '../library/entry_status.dart';
import '../library/library_row.dart';
import '../library/search_filter.dart' show likedScore;

/// The titles on the list that Discover's shelves can begin from, best to ask
/// first: what the user scored [likedScore] or more, or, with nothing scored
/// so, what they finished without a score. One for each franchise. The one
/// changed last leads and the rest take turns by [day], so the page is another
/// one tomorrow.
List<LibraryEntry> orderLiked(Iterable<LibraryEntry> entries, DateTime day) {
  List<LibraryEntry> pick(bool Function(LibraryEntry entry) likes) {
    final franchises = <int>{};
    final newest = [
      for (final entry in entries)
        if (entry.malId != null && likes(entry)) entry,
    ]..sort((first, second) => second.changedAt.compareTo(first.changedAt));
    return [
      for (final entry in newest)
        if (franchises.add(entry.franchiseId ?? entry.malId!)) entry,
    ];
  }

  var liked = pick((entry) => (entry.score ?? 0) >= likedScore);
  if (liked.isEmpty) {
    liked = pick(
      (entry) => entry.status == EntryStatus.completed && entry.score == null,
    );
  }
  if (liked.length < 3) return liked;
  final [first, ...rest] = liked;
  final turn =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay %
      rest.length;
  return [first, ...rest.skip(turn), ...rest.take(turn)];
}
