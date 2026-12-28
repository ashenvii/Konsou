import 'dart:convert';

import 'package:drift/drift.dart' show QueryRow;

import '../data/databases.dart';
import '../data/record_database.dart';
import 'aired_episodes.dart';
import 'entry_status.dart';
import 'fold_franchises.dart';
import 'library_row.dart';
import 'title_language.dart';

/// Every entry as the Library reads it, joined with its MAL details. The
/// aired count is as of [now].
Future<List<LibraryEntry>> loadLibraryEntries(
  Databases databases,
  TitleLanguage language, {
  DateTime? now,
}) => _readEntries(databases.record, language, now: now);

Future<List<LibraryEntry>> _readEntries(
  RecordDatabase record,
  TitleLanguage language, {
  DateTime? now,
}) async {
  final asOf = now ?? DateTime.now();
  final rows = await record.customSelect('''
    SELECT entry.entry_id, entry.name, entry.status, entry.episodes_watched,
      entry.score, entry.added_at, entry.updated_at,
      reference.provider_id AS mal_id,
      detail.provider_id IS NOT NULL AS has_details,
      detail.provider_id IS NOT NULL AND NOT ($_scoreCheckedSql) AS score_pending,
      detail.title, detail.title_english, detail.title_japanese,
      detail.media_type, detail.start_date, detail.episodes, detail.mal_score,
      detail.airing_status = 'not_yet_aired' AS not_aired,
      detail.airing_status,
      json_extract(detail.json, '\$.start_season.season') AS season,
      json_extract(detail.json, '\$.broadcast.day_of_the_week') AS broadcast_day,
      json_extract(detail.json, '\$.broadcast.start_time') AS broadcast_time,
      (SELECT json_group_array(json_extract(value, '\$.name'))
        FROM json_each(detail.json, '\$.genres')) AS genres,
      (SELECT json_group_array(json_extract(value, '\$.name'))
        FROM json_each(detail.json, '\$.studios')) AS studios,
      coalesce(entry.notes, '') != '' AS has_notes,
      json_type(detail.json, '\$.studios') IS NOT NULL AS has_genres,
      json_extract(detail.json, '\$.source') AS source,
      json_extract(detail.json, '\$.rating') AS age_rating,
      json_extract(detail.json, '\$.average_episode_duration') AS seconds,
      json_extract(detail.json, '\$.num_list_users') AS members,
      link.franchise_provider_id, link.is_extra
    FROM $entryWithMalDetails
    LEFT JOIN details.franchise_link link
      ON link.entry_id = entry.entry_id AND link.is_placeholder = 0
    ''').get();
  return [
    for (final row in rows)
      LibraryEntry(
        entryId: row.read<String>('entry_id'),
        name: _pickTitleName(row, language),
        status: EntryStatus.parse(row.read<String>('status')),
        episodesWatched: row.read<int>('episodes_watched'),
        addedAt: row.read<int>('added_at'),
        changedAt: row.read<int>('updated_at'),
        score: row.read<int?>('score'),
        malScore: row.read<double?>('mal_score'),
        malId: row.read<int?>('mal_id'),
        hasDetails: row.read<bool>('has_details'),
        scorePending: row.read<bool>('score_pending'),
        episodes: row.read<int?>('episodes'),
        mediaType: row.read<String?>('media_type'),
        startDate: row.read<String?>('start_date'),
        broadcastDay: row.read<String?>('broadcast_day'),
        broadcastTime: row.read<String?>('broadcast_time'),
        franchiseId: row.read<int?>('franchise_provider_id'),
        isExtra: row.read<bool?>('is_extra') ?? false,
        isNotAired: row.read<bool?>('not_aired') ?? false,
        airingStatus: row.read<String?>('airing_status'),
        season: row.read<String?>('season'),
        genres: _readNames(row, 'genres'),
        studios: _readNames(row, 'studios'),
        hasNotes: row.read<bool>('has_notes'),
        hasGenres: row.read<bool>('has_genres'),
        source: row.read<String?>('source'),
        ageRating: row.read<String?>('age_rating'),
        secondsPerEpisode: row.read<int?>('seconds'),
        members: row.read<int?>('members'),
        // a finished title has every episode out
        airedEpisodes: row.read<String?>('airing_status') == 'finished_airing'
            ? row.read<int?>('episodes')
            : _readSchedule(row).countAired(asOf),
      ),
  ];
}

AiringSchedule _readSchedule(QueryRow row) => AiringSchedule(
  airingStatus: row.read<String?>('airing_status'),
  mediaType: row.read<String?>('media_type'),
  startDate: row.read<String?>('start_date'),
  broadcastDay: row.read<String?>('broadcast_day'),
  broadcastTime: row.read<String?>('broadcast_time'),
  total: row.read<int?>('episodes'),
);

List<String> _readNames(QueryRow row, String column) {
  final names = row.read<String?>(column);
  if (names == null) return const [];
  return [
    for (final name in jsonDecode(names) as List)
      if (name is String) name,
  ];
}

/// The Library's rows: entries with franchises folded.
Future<List<LibraryRow>> loadLibraryRows(
  Databases databases,
  TitleLanguage language,
) async => foldFranchises(await loadLibraryEntries(databases, language));

/// [loadLibraryRows] on a short-lived isolate of its own, through drift's
/// `computeWithDatabase`: the read rows land there, not
/// here, and turning several thousand into rows and folding the franchises
/// never holds up a frame. The rows come back without being copied. Every
/// background save reloads the Library, so this runs often while the app
/// fetches details.
Future<List<LibraryRow>> loadLibraryRowsAside(
  Databases databases,
  TitleLanguage language,
) => databases.record.computeWithDatabase(
  connect: RecordDatabase.new,
  computation: (record) async =>
      foldFranchises(await _readEntries(record, language)),
);

/// A row's title in the user's language, else the entry's own name.
String _pickTitleName(QueryRow row, TitleLanguage language) =>
    orderTitles(
      language,
      romaji: row.read<String?>('title'),
      english: row.read<String?>('title_english'),
      japanese: row.read<String?>('title_japanese'),
    ).firstOrNull ??
    row.read<String?>('name') ??
    '';

/// The user's title language setting.
Future<TitleLanguage> readTitleLanguage(RecordDatabase record) async =>
    TitleLanguage.parse(await record.readSetting(titleLanguageKey));

/// What a card shows of a saved title: its shown name, type, start date,
/// episode count, MAL score, airing status, and of a series on the air the
/// episodes out so far and when the next one comes.
typedef TitleFacts = ({
  String name,
  String? mediaType,
  String? startDate,
  int? episodes,
  double? malScore,
  bool scorePending,
  String? airingStatus,
  int? airedEpisodes,
  DateTime? nextEpisode,
});

/// The facts of the saved titles among [malIds], the aired count as of [now].
Future<Map<int, TitleFacts>> readTitleFacts(
  RecordDatabase record,
  Iterable<int> malIds,
  TitleLanguage language, {
  required DateTime now,
}) async => {
  for (final row in await record.customSelect('''
    SELECT provider_id, title, title_english, title_japanese, media_type,
      start_date, episodes, mal_score, airing_status,
      NOT ($_scoreCheckedSql) AS score_pending,
      json_extract(json, '\$.broadcast.day_of_the_week') AS broadcast_day,
      json_extract(json, '\$.broadcast.start_time') AS broadcast_time,
      NULL AS name
    FROM details.detail
    WHERE provider = 'mal' AND provider_id IN (${malIds.join(', ')})
    ''').get())
    row.read<int>('provider_id'): _readFacts(row, language, now),
};

TitleFacts _readFacts(QueryRow row, TitleLanguage language, DateTime now) {
  final schedule = _readSchedule(row);
  final aired = schedule.countAired(now, zeroBeforeAiring: false);
  return (
    name: _pickTitleName(row, language),
    mediaType: row.read<String?>('media_type'),
    startDate: row.read<String?>('start_date'),
    episodes: row.read<int?>('episodes'),
    malScore: row.read<double?>('mal_score'),
    scorePending: row.read<bool>('score_pending'),
    airingStatus: row.read<String?>('airing_status'),
    airedEpisodes: aired,
    nextEpisode: aired == null ? null : schedule.findNext(aired),
  );
}

/// The entry on each of the MAL pages among [malIds]; where two entries share
/// a page, the one changed last.
Future<
  Map<
    int,
    ({String entryId, EntryStatus status, int episodesWatched, int? score})
  >
>
readEntriesOnPages(RecordDatabase record, Iterable<int> malIds) async => {
  for (final row in await record.customSelect('''
    SELECT entry.entry_id, entry.status, entry.episodes_watched, entry.score,
      reference.provider_id
    FROM entry JOIN $malReferenceJoin
    WHERE reference.provider_id IN (${malIds.join(', ')})
    ORDER BY entry.updated_at, entry.entry_id DESC
    ''').get())
    row.read<int>('provider_id'): (
      entryId: row.read<String>('entry_id'),
      status: EntryStatus.parse(row.read<String>('status')),
      episodesWatched: row.read<int>('episodes_watched'),
      score: row.read<int?>('score'),
    ),
};

/// True for a saved detail row that has been asked for MAL's score. MAL leaves
/// mean out for an unscored title but always sends the scorer count, so a row
/// with no scorer count was saved before the score was asked for.
const _scoreCheckedSql = "json_type(json, '\$.num_scoring_users') IS NOT NULL";
