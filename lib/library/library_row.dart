import 'aired_episodes.dart';
import 'entry_status.dart';

/// One entry as the Library reads it, before franchises are folded.
class LibraryEntry {
  const LibraryEntry({
    required this.entryId,
    required this.name,
    required this.status,
    required this.episodesWatched,
    required this.addedAt,
    required this.changedAt,
    this.score,
    this.malScore,
    this.malId,
    this.hasDetails = false,
    this.scorePending = false,
    this.episodes,
    this.mediaType,
    this.startDate,
    this.broadcastDay,
    this.broadcastTime,
    this.franchiseId,
    this.isExtra = false,
    this.isNotAired = false,
    this.airingStatus,
    this.season,
    this.genres = const [],
    this.studios = const [],
    this.hasNotes = false,
    this.airedEpisodes,
    this.hasGenres = false,
    this.source,
    this.ageRating,
    this.secondsPerEpisode,
    this.members,
    this.forYou = const [],
    this.isListed = true,
  });

  final String entryId;

  /// The title in the user's language, else the saved name, else empty.
  final String name;
  final EntryStatus status;
  final int episodesWatched;
  final int addedAt;
  final int changedAt;
  final int? score;

  /// MAL's mean score, or null when too few users have scored the title.
  final double? malScore;
  final int? malId;
  final bool hasDetails;

  /// Details saved, but MAL's score not asked for yet.
  final bool scorePending;
  final int? episodes;
  final String? mediaType;

  /// As MAL gives it: a full date, or only a year or a month.
  final String? startDate;

  /// The day in Japan it airs on each week, as MAL gives it: friday.
  final String? broadcastDay;

  /// The time of day in Japan it airs at each week, "23:00".
  final String? broadcastTime;

  /// The MAL id of the franchise's title, or null when the scan has not placed
  /// the entry yet.
  final int? franchiseId;
  final bool isExtra;
  final bool isNotAired;

  /// MAL's airing status: currently_airing, finished_airing, not_yet_aired.
  final String? airingStatus;

  /// MAL's start season: winter, spring, summer or fall.
  final String? season;

  /// Genres, themes and demographics by name, as MAL lists them.
  final List<String> genres;
  final List<String> studios;
  final bool hasNotes;

  /// The episodes out so far as of the load, the whole count once finished.
  final int? airedEpisodes;

  /// Saved with its genres and studios (empty ones included), which titles
  /// saved before they were asked for are still waiting on.
  final bool hasGenres;

  /// What it was made from, as MAL gives it: manga, light_novel.
  final String? source;

  /// MAL's age rating, as MAL gives it: pg_13.
  final String? ageRating;
  final int? secondsPerEpisode;

  /// How many people on MAL have it on their list.
  final int? members;

  /// Why it suits the user, by their own list; only a search works it out.
  final List<String> forYou;

  /// Off for a title that only stands in for one a search found.
  final bool isListed;

  AiringSchedule get schedule => AiringSchedule(
    airingStatus: airingStatus,
    mediaType: mediaType,
    startDate: startDate,
    total: (episodes ?? 0) > 0 ? episodes : null,
    broadcastDay: broadcastDay,
    broadcastTime: broadcastTime,
  );

  /// The entry with another status, episode count and score, as the shown
  /// entry has them.
  LibraryEntry withProgress(
    EntryStatus status,
    int episodesWatched,
    int? score,
  ) => _with(status, episodesWatched, score);

  /// The entry with what it has not saved filled in from [page], the same
  /// title as a search found it, and with why it suits the user.
  LibraryEntry withFound(LibraryEntry? page, {List<String>? forYou}) =>
      _with(status, episodesWatched, score, page: page, forYou: forYou);

  LibraryEntry _with(
    EntryStatus status,
    int episodesWatched,
    int? score, {
    LibraryEntry? page,
    List<String>? forYou,
  }) => LibraryEntry(
    entryId: entryId,
    name: name,
    status: status,
    episodesWatched: episodesWatched,
    addedAt: addedAt,
    changedAt: changedAt,
    score: score,
    malScore: malScore ?? page?.malScore,
    malId: malId,
    hasDetails: hasDetails,
    scorePending: scorePending,
    episodes: episodes ?? page?.episodes,
    mediaType: mediaType ?? page?.mediaType,
    startDate: startDate ?? page?.startDate,
    broadcastDay: broadcastDay ?? page?.broadcastDay,
    broadcastTime: broadcastTime ?? page?.broadcastTime,
    franchiseId: franchiseId,
    isExtra: isExtra,
    isNotAired: isNotAired,
    airingStatus: airingStatus ?? page?.airingStatus,
    season: season ?? page?.season,
    genres: genres.isEmpty ? page?.genres ?? genres : genres,
    studios: studios.isEmpty ? page?.studios ?? studios : studios,
    hasNotes: hasNotes,
    airedEpisodes: airedEpisodes,
    hasGenres: hasGenres,
    source: source ?? page?.source,
    ageRating: ageRating ?? page?.ageRating,
    secondsPerEpisode: secondsPerEpisode ?? page?.secondsPerEpisode,
    members: members ?? page?.members,
    forYou: forYou ?? this.forYou,
    isListed: isListed,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LibraryEntry &&
          other.entryId == entryId &&
          other.name == name &&
          other.status == status &&
          other.episodesWatched == episodesWatched &&
          other.addedAt == addedAt &&
          other.changedAt == changedAt &&
          other.score == score &&
          other.malScore == malScore &&
          other.malId == malId &&
          other.hasDetails == hasDetails &&
          other.scorePending == scorePending &&
          other.episodes == episodes &&
          other.mediaType == mediaType &&
          other.startDate == startDate &&
          other.broadcastDay == broadcastDay &&
          other.broadcastTime == broadcastTime &&
          other.franchiseId == franchiseId &&
          other.isExtra == isExtra &&
          other.isNotAired == isNotAired &&
          other.airingStatus == airingStatus &&
          other.season == season &&
          _sameItems(other.genres, genres) &&
          _sameItems(other.studios, studios) &&
          other.hasNotes == hasNotes &&
          other.airedEpisodes == airedEpisodes &&
          other.hasGenres == hasGenres &&
          other.source == source &&
          other.ageRating == ageRating &&
          other.secondsPerEpisode == secondsPerEpisode &&
          other.members == members &&
          _sameItems(other.forYou, forYou) &&
          other.isListed == isListed;

  @override
  int get hashCode => Object.hashAll([
    entryId,
    name,
    status,
    episodesWatched,
    addedAt,
    changedAt,
    score,
    malScore,
    malId,
    hasDetails,
    scorePending,
    episodes,
    mediaType,
    startDate,
    broadcastDay,
    broadcastTime,
    franchiseId,
    isExtra,
    isNotAired,
    airingStatus,
    season,
    Object.hashAll(genres),
    Object.hashAll(studios),
    hasNotes,
    airedEpisodes,
    hasGenres,
    source,
    ageRating,
    secondsPerEpisode,
    members,
    Object.hashAll(forYou),
    isListed,
  ]);
}

/// One row of the Library: an entry, or a franchise standing for the season
/// the user is on.
class LibraryRow {
  const LibraryRow({
    required this.current,
    required this.entryIds,
    required this.addedAt,
    required this.changedAt,
    this.seasonsDone,
    this.seasonsTotal,
    this.seasonNumber,
  });

  final LibraryEntry current;

  final List<String> entryIds;

  /// The newest add and the newest change among those entries.
  final int addedAt;
  final int changedAt;

  /// Seasons finished and seasons on the list, only for a franchise with more
  /// than one season on the list.
  final int? seasonsDone;
  final int? seasonsTotal;

  /// The season the row stands for, counted among the seasons on the list in
  /// release order (2 for the second you have), only for a franchise.
  final int? seasonNumber;

  String get entryId => current.entryId;
  String get name => current.name;
  EntryStatus get status => current.status;
  int get episodesWatched => current.episodesWatched;
  int? get score => current.score;
  double? get malScore => current.malScore;
  int? get malId => current.malId;
  int? get episodes => current.episodes;
  String? get mediaType => current.mediaType;
  String? get startDate => current.startDate;
  bool get isNotAired => current.isNotAired;

  /// No MAL page: Konsou has not found one yet.
  bool get isNotLinked => current.malId == null;

  /// MAL's score is still on its way: a skeleton, not a "?".
  bool get isScorePending => current.scorePending;

  /// A MAL page, but its details have not come in yet.
  bool get isLoadingDetails => current.malId != null && !current.hasDetails;

  bool get isFranchise => seasonsTotal != null;

  /// Always true for a single entry; a franchise only once every season on the
  /// list is done.
  bool get allSeasonsDone => !isFranchise || seasonsDone == seasonsTotal;

  /// Whether one of its entries is among [ids]. A franchise's row stands for
  /// another season once one is finished, so the row an edit was made on is
  /// found by any of them, not by [entryId].
  bool holdsAny(Set<String> ids) =>
      ids.isNotEmpty && entryIds.any(ids.contains);

  /// The row with its current entry at another status, count and score.
  LibraryRow withProgress(
    EntryStatus status,
    int episodesWatched,
    int? score,
  ) => LibraryRow(
    current: current.withProgress(status, episodesWatched, score),
    entryIds: entryIds,
    addedAt: addedAt,
    changedAt: changedAt,
    seasonsDone: seasonsDone,
    seasonsTotal: seasonsTotal,
    seasonNumber: seasonNumber,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LibraryRow &&
          other.current == current &&
          _sameItems(other.entryIds, entryIds) &&
          other.addedAt == addedAt &&
          other.changedAt == changedAt &&
          other.seasonsDone == seasonsDone &&
          other.seasonsTotal == seasonsTotal &&
          other.seasonNumber == seasonNumber;

  @override
  int get hashCode => Object.hash(
    current,
    Object.hashAll(entryIds),
    addedAt,
    changedAt,
    seasonsDone,
    seasonsTotal,
    seasonNumber,
  );
}

/// The rows as the screen holds them. Two snapshots with the same rows are
/// equal, so a reload that found nothing new does not rebuild the screen.
class RowsSnapshot {
  const RowsSnapshot(this.rows);

  final List<LibraryRow>? rows;

  @override
  bool operator ==(Object other) =>
      other is RowsSnapshot && _sameItems(other.rows, rows);

  @override
  int get hashCode => Object.hashAll(rows ?? const []);
}

bool _sameItems<T>(List<T>? first, List<T>? second) {
  if (identical(first, second)) return true;
  if (first == null || second == null || first.length != second.length) {
    return false;
  }
  for (var i = 0; i < first.length; i++) {
    if (first[i] != second[i]) return false;
  }
  return true;
}
