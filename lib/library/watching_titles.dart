import 'aired_episodes.dart';
import 'library_row.dart';

/// Where a title of the Watching page stands at a moment.
enum WatchingPlace {
  /// An episode is out that has not been watched, or it cannot be told.
  ready,

  /// The next one has a time.
  coming,

  /// The next one has none.
  undated,

  /// Every episode is watched.
  seen,
}

/// A Library row as the Watching page shows it: how many episodes are out,
/// null when that cannot be told, and when the next one comes.
class WatchingTitle {
  const WatchingTitle({
    required this.row,
    required this.place,
    this.aired,
    this.lastAt,
    this.nextAt,
  });

  final LibraryRow row;
  final WatchingPlace place;
  final int? aired;

  /// When the newest episode came out, for one on the air.
  final DateTime? lastAt;
  final DateTime? nextAt;

  bool get isOnAir => row.current.airingStatus == 'currently_airing';
}

/// The Watching page's titles, each group in the order it is shown.
typedef WatchingTitles = ({
  List<WatchingTitle> ready,
  List<WatchingTitle> coming,
  List<WatchingTitle> undated,
  List<WatchingTitle> seen,
});

// with no total, more weeks than this have had weeks off in them, so how many
// episodes are out cannot be told from the start date
const _mostWeeksWithoutTotal = 52;

/// How [row] stands at [now].
WatchingTitle placeWatching(LibraryRow row, DateTime now) {
  final title = row.current;
  final known = title.episodes ?? 0;
  final total = known > 0 ? known : null;
  var aired = title.airingStatus == 'finished_airing'
      ? total
      : countAiredEpisodes(
          airingStatus: title.airingStatus,
          mediaType: title.mediaType,
          startDate: title.startDate,
          broadcastTime: title.broadcastTime,
          total: total,
          now: now,
        );
  if (total == null && aired != null && aired > _mostWeeksWithoutTotal) {
    aired = null;
  }
  final watched = title.episodesWatched;
  if (total != null && watched >= total) {
    return WatchingTitle(row: row, place: WatchingPlace.seen, aired: aired);
  }
  DateTime? timeAfter(int count, {int? total}) => findNextEpisode(
    aired: count,
    startDate: title.startDate,
    broadcastTime: title.broadcastTime,
    total: total,
  );
  final next = aired == null || title.airingStatus == 'finished_airing'
      ? null
      : timeAfter(aired, total: total);
  final ready = aired == null || watched < aired;
  // one that should have begun, but that MAL has not said has, has no time
  final dated = next != null && next.isAfter(now);
  return WatchingTitle(
    row: row,
    place: ready
        ? WatchingPlace.ready
        : dated
        ? WatchingPlace.coming
        : WatchingPlace.undated,
    aired: aired,
    lastAt: title.airingStatus == 'currently_airing' && (aired ?? 0) > 0
        ? timeAfter(aired! - 1)
        : null,
    nextAt: dated ? next : null,
  );
}

/// [rows] as the Watching page shows them at [now]: what is ready with the
/// newest episode first and then what was changed last, and what is coming
/// with the soonest first.
WatchingTitles groupWatching(List<LibraryRow> rows, DateTime now) {
  final titles = [for (final row in rows) placeWatching(row, now)];
  List<WatchingTitle> at(WatchingPlace place) => [
    for (final title in titles)
      if (title.place == place) title,
  ];
  int byChange(WatchingTitle a, WatchingTitle b) =>
      b.row.changedAt.compareTo(a.row.changedAt);
  return (
    ready: at(WatchingPlace.ready)
      ..sort(
        (a, b) => switch ((a.lastAt, b.lastAt)) {
          (final first?, final second?) when first != second =>
            second.compareTo(first),
          (_?, null) => -1,
          (null, _?) => 1,
          _ => byChange(a, b),
        },
      ),
    coming: at(WatchingPlace.coming)
      ..sort((a, b) => a.nextAt!.compareTo(b.nextAt!)),
    undated: at(WatchingPlace.undated)..sort(byChange),
    seen: at(WatchingPlace.seen)..sort(byChange),
  );
}
