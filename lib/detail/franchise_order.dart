import 'watch_order.dart';

/// How the Franchise list runs (DECISIONS "Detail Franchise").
enum FranchiseOrder {
  /// MyAnimeList's sequel and prequel links, the ones both titles confirm.
  story,

  /// By start date.
  release,
}

/// The story titles in MAL's sequel order, then the extras by release date.
/// A title comes after every title linked as its prequel; among titles free
/// to come next, the earlier release goes first, so titles with no confirmed
/// link fall in by date. A loop in the links is broken the same way.
List<WatchOrderRow> orderByStory(WatchOrder order) {
  final byRelease = order.rows;
  final story = [
    for (final row in byRelease)
      if (!row.isExtra) row,
  ];
  final ids = {for (final row in story) row.malId};
  final waitingOn = {for (final id in ids) id: 0};
  for (final MapEntry(key: before, value: afters) in order.sequels.entries) {
    if (!ids.contains(before)) continue;
    for (final after in afters) {
      if (waitingOn[after] case final count?) waitingOn[after] = count + 1;
    }
  }
  final placed = <WatchOrderRow>[];
  final left = [...story];
  while (left.isNotEmpty) {
    // the release order is the tie-break, and the way out of a loop
    final next = left.firstWhere(
      (row) => waitingOn[row.malId] == 0,
      orElse: () => left.first,
    );
    left.remove(next);
    placed.add(next);
    for (final after in order.sequels[next.malId] ?? const <int>[]) {
      if (waitingOn[after] case final count?) waitingOn[after] = count - 1;
    }
  }
  return [
    ...placed,
    for (final row in byRelease)
      if (row.isExtra) row,
  ];
}

/// The rows to list, in [by] order, without extras when [hideExtras], with
/// the titles not aired yet kept together at the end.
List<WatchOrderRow> listFranchise(
  WatchOrder order, {
  required FranchiseOrder by,
  required bool hideExtras,
}) {
  final rows = switch (by) {
    FranchiseOrder.story => orderByStory(order),
    FranchiseOrder.release => order.rows,
  }.where((row) => !hideExtras || !row.isExtra);
  return [
    for (final row in rows)
      if (!row.isNotAired) row,
    for (final row in rows)
      if (row.isNotAired) row,
  ];
}

/// The story title after the open one in the story order, or null when the
/// open title is an extra or the last of the story.
int? findNextUp(WatchOrder order) {
  final story = [
    for (final row in orderByStory(order))
      if (!row.isExtra) row,
  ];
  final open = story.indexWhere((row) => row.isOpenTitle);
  if (open < 0 || open + 1 >= story.length) return null;
  return story[open + 1].malId;
}

/// The note over the list in story order: where the order comes from.
const storyNote = 'Order curated by MyAnimeList users.';

/// The note over the list by release date.
const releaseNote = 'Ordered by release date.';

/// The note when the franchise has no sequel or prequel links.
const noStoryNote =
    'No sequels or prequels on MyAnimeList. Ordered by release date.';

/// Whether the franchise has a story of more than one title. Without one
/// nothing is an extra to hide, and the list runs by release date.
bool hasStory(WatchOrder order) =>
    order.rows.where((row) => !row.isExtra).length > 1;
