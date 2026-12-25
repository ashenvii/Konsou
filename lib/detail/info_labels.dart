import '../library/row_labels.dart';
import 'title_details.dart';

/// "29 Sep 2023 to 22 Mar 2024", "29 Sep 2023 to ?" while it airs, or the one
/// date for a title that has no end.
String? _formatAired(TitleDetails details) {
  final start = formatMalDate(details.startDate);
  if (start == null) return null;
  final end = formatMalDate(details.endDate);
  if (end == start) return start;
  if (end != null) return '$start to $end';
  final airing = details.airingStatus == 'currently_airing';
  return airing ? '$start to ?' : start;
}

/// A title's season, such as Fall 2023, or null when unknown.
String? _formatSeason(TitleDetails details) {
  final season = details.season;
  final year = details.seasonYear;
  if (season == null || year == null) return null;
  return '${capitalise(season)} $year';
}

/// "Sundays at 23:00 JST". MAL gives Japan time.
String? _formatBroadcast(TitleDetails details) {
  final day = details.broadcastDay;
  if (day == null || day.isEmpty) return null;
  final plural = '${capitalise(day)}s';
  final time = details.broadcastTime;
  return time == null || time.isEmpty ? plural : '$plural at $time JST';
}

/// "24 min per episode", or "15 sec" for a clip under a minute.
String? _formatDuration(TitleDetails details) {
  final seconds = details.secondsPerEpisode;
  if (seconds == null) return null;
  final minutes = (seconds / 60).round();
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  final text = seconds < 60
      ? '$seconds sec'
      : hours == 0
      ? '$minutes min'
      : rest == 0
      ? '$hours hr'
      : '$hours hr $rest min';
  return details.episodes == 1 ? text : '$text per episode';
}

const _ratings = {
  'g': 'G, all ages',
  'pg': 'PG, children',
  'pg_13': 'PG-13, teens 13 or older',
  'r': 'R, 17+ (violence and profanity)',
  'r+': 'R+, mild nudity',
  'rx': 'Rx, hentai',
};

/// MAL's age rating in words, or null when there is none.
String? _formatRating(String? rating) =>
    rating == null || rating.isEmpty ? null : _ratings[rating] ?? rating;

/// "light_novel" as "Light novel".
String? _formatSource(String? source) {
  if (source == null || source.isEmpty) return null;
  return capitalise(source.replaceAll('_', ' '));
}

/// MAL's airing status in its own words.
String? _formatAiring(String? status) => switch (status) {
  'currently_airing' => 'Currently airing',
  'finished_airing' => 'Finished airing',
  'not_yet_aired' => 'Not yet aired',
  _ => null,
};

/// What the top of the Detail page says of a title in a few words: what it
/// is, when it came, how long it is and who made it. A film says its length
/// rather than "1 episode". What MAL did not give is left out.
List<String> listTopFacts(TitleDetails details) {
  final type = details.mediaType;
  final episodes = details.episodes;
  final length = episodes == 1 ? _formatDuration(details) : null;
  return [
    if (type != null && type.isNotEmpty) formatType(type),
    ?_formatSeason(details) ?? formatYear(details.startDate),
    if (length != null)
      length
    else if (episodes != null && episodes > 0)
      formatEpisodes(episodes),
    if (details.studios.isNotEmpty) details.studios.join(', '),
  ];
}

/// The title's facts for the Detail page's facts column, in small groups under
/// a name each. A fact MAL did not give is null; a broadcast slot is left out
/// unless the title is a series on the air, and a name it does not have is no
/// fact. The genres are tags at the top of the page, so they are not here.
/// [names] off leaves the title's other names out.
List<(String, List<(String, String?)>)> groupFacts(
  TitleDetails details, {
  bool names = true,
}) {
  final type = details.mediaType;
  final episodes = details.episodes;
  final broadcast = _formatBroadcast(details);
  final airsWeekly = type == 'tv' && details.airingStatus == 'currently_airing';
  return [
    (
      'Broadcast',
      [
        ('Type', type == null || type.isEmpty ? null : formatType(type)),
        ('Episodes', episodes == null || episodes <= 0 ? null : '$episodes'),
        ('Status', _formatAiring(details.airingStatus)),
        ('Aired', _formatAired(details)),
        ('Season', _formatSeason(details)),
        if (broadcast != null || airsWeekly) ('Slot', broadcast),
        ('Length', _formatDuration(details)),
      ],
    ),
    (
      'Made by',
      [
        ('Studio', details.studios.isEmpty ? null : details.studios.join(', ')),
        ('Source', _formatSource(details.source)),
      ],
    ),
    if (names)
      (
        'Names',
        [
          if (details.englishName case final name?) ('English', name),
          if (details.japaneseName case final name?) ('Japanese', name),
          if (details.synonyms.isNotEmpty)
            ('Also', details.synonyms.join(', ')),
        ],
      ),
    ('Good to know', [('Rating', _formatRating(details.rating))]),
  ];
}
