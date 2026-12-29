import 'count_format.dart';
import 'entry_status.dart';
import 'library_row.dart';

/// The word for a MAL media type: "TV", "Movie", "TV Special".
String formatType(String type) => _typeNames[type] ?? capitalise(type);

const _typeNames = {
  'tv': 'TV',
  'movie': 'Movie',
  'ova': 'OVA',
  'ona': 'ONA',
  'special': 'Special',
  'tv_special': 'TV Special',
  'cm': 'CM',
  'pv': 'PV',
  'music': 'Music',
};

/// What stands between the parts of a small line.
const partsDot = ' · ';

/// The parts of a small line joined by [partsDot], the empty ones left out:
/// "TV · 2023".
String joinParts(Iterable<String?> parts) =>
    parts.where((part) => part != null && part.isNotEmpty).join(partsDot);

/// The year at the front of a MAL date, "2023" from "2023-10-06", null with
/// none.
String? formatYear(String? date) =>
    date != null && date.length >= 4 ? date.substring(0, 4) : null;

/// A media type as MAL gives it in words, null when MAL gives none.
String? _typeWords(String? type) =>
    type == null || type.isEmpty ? null : formatType(type);

/// The small line under a title, from a media type and a start date as MAL
/// gives them: "TV · 2023". A part MAL has not given is left out; with neither
/// it is empty.
String formatTypeYear(String? type, String? date) =>
    joinParts([_typeWords(type), formatYear(date)]);

/// The line under a row's name: "TV · 2023", or the whole date for a title
/// not aired yet ("Movie · 12 Jan 2027"), "?" where MAL gives no date.
String formatTypeWhen(String? type, String? date, {required bool notAired}) =>
    joinParts([_typeWords(type), formatCardWhen(date, notAired: notAired)]);

/// What a title was made from, "Light novel" from "light_novel".
String formatSource(String source) => capitalise(source.replaceAll('_', ' '));

/// The text with its first letter in upper case.
String capitalise(String text) => text[0].toUpperCase() + text.substring(1);

/// A count of episodes in words, such as 12 episodes.
String formatEpisodes(int n) => formatCountOf(n, 'episode');

/// A month's name, 1 for January. Short gives the first three letters.
String formatMonth(int month, {bool short = false}) {
  final name = _monthNames[month - 1];
  return short ? name.substring(0, 3) : name;
}

/// "14 Nov 2026".
String formatDate(DateTime date) =>
    '${date.day} ${formatMonth(date.month, short: true)} ${date.year}';

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// A date as MAL gives it, as much as is known: "29 Sep 2023", "Sep 2023",
/// "2023". Null when there is none.
String? formatMalDate(String? date) {
  if (date == null || date.length < 4) return null;
  final parts = date.split('-');
  final year = parts[0];
  final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
  final day = parts.length > 2 ? int.tryParse(parts[2]) : null;
  if (month == null || month < 1 || month > 12) return year;
  final name = formatMonth(month, short: true);
  return day == null ? '$name $year' : '$day $name $year';
}

/// What a count display reads: [done] out of [total] ("?" while MAL has none),
/// then [unit]: none for your episodes, "aired" for the episodes out so far of
/// a title airing that is not on your list (`countAiredEpisodes`), "ep" for a
/// total alone.
typedef CardCount = ({String? done, String total, String? unit});

/// A card's count: watched of total on the list, else aired or the total.
CardCount countCard({
  required bool onList,
  int watched = 0,
  int? total,
  int? aired,
}) {
  final known = total != null && total > 0 ? '$total' : '?';
  if (onList) return (done: '$watched', total: known, unit: null);
  if (aired != null) return (done: '$aired', total: known, unit: 'aired');
  return (done: null, total: known, unit: 'ep');
}

/// A Library row's count: your episodes of the season it stands for, all of
/// them once it is completed.
CardCount countLibraryRow(LibraryRow row) {
  final total = row.episodes ?? 0;
  return countCard(
    onList: true,
    watched: row.status == EntryStatus.completed && total > 0
        ? total
        : row.episodesWatched,
    total: total,
  );
}

/// How many episodes are out and not watched yet of a title on the air, as
/// "2 behind"; null when there are none. Without a total it is not said: a
/// title that has run for years took weeks off, which the count of weeks since
/// it began does not know. [aired] is a newer count than the row was read
/// with.
String? formatBehind(LibraryRow row, {int? aired}) {
  final title = row.current;
  final total = title.episodes ?? 0;
  final out = aired ?? title.airedEpisodes;
  if (title.airingStatus != 'currently_airing' || total <= 0 || out == null) {
    return null;
  }
  final behind = out - row.episodesWatched;
  return row.status.isWatching && behind > 0 ? '$behind behind' : null;
}

/// How much of the season a Library row stands for is watched, 0 to 1, as
/// its count fills; null when MAL gives no total.
double? getWatchedShare(LibraryRow row) =>
    shareWatched(row.episodesWatched, row.episodes);

/// [watched] of [total], 0 to 1, as a count fills; null with no total.
double? shareWatched(int watched, int? total) =>
    total != null && total > 0 ? watched / total : null;

/// MAL's score as MAL writes it, "?" when too few users have scored it.
String formatMalScore(double? score) => score?.toStringAsFixed(2) ?? '?';

/// When a title came out: the year, or the whole date for a title still to
/// air, "?" with no date.
String formatCardWhen(String? startDate, {required bool notAired}) {
  if (notAired) return formatMalDate(startDate) ?? '?';
  return formatYear(startDate) ?? '?';
}

/// What a title says, aloud or drawn, while its details come in.
const loadingDetails = 'Loading details';

/// The title to draw or say. An entry whose name has not come in yet says so.
String formatTitle(String name) => name.isEmpty ? loadingDetails : name;

/// Where a franchise row stands, for its quick panel: the season the row
/// stands for among those on your list, "Season 2 of 3", or "All 3 seasons"
/// once all are done. Null for a row that is one title.
String? formatPanelSeason(LibraryRow row) {
  final season = row.seasonNumber;
  final seasons = row.seasonsTotal;
  if (season == null || seasons == null) return null;
  return row.allSeasonsDone
      ? 'All $seasons seasons'
      : 'Season $season of $seasons';
}

/// The [parts] there are, as a screen reader says them in one breath.
String joinSpoken(Iterable<String> parts) =>
    parts.where((part) => part.isNotEmpty).join(', ');

/// What a screen reader says for [row], shown as [name]: "Sousou no Frieren,
/// Watching, 4 of 28 episodes, your score 9".
String describeLibraryRow(LibraryRow row, String name) {
  final total = row.episodes ?? 0;
  final watched = countLibraryRow(row).done;
  return joinSpoken([
    formatTitle(name),
    row.status.label,
    if (row.isNotLinked)
      'Not linked'
    else if (total > 0)
      '$watched of ${formatCountOf(total, 'episode')}',
    ?formatBehind(row),
    if (row.score case final score?) formatYourScore(score),
  ]);
}

/// A score as a line about a title says it.
String formatYourScore(int score) => 'your score $score';
