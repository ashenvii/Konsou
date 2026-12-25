import 'dart:math';

import '../library/entry_status.dart';
import 'list_file_refused.dart';
import 'read_xml.dart';

/// One title as MyAnimeList's list file holds it.
class MalTitle {
  const MalTitle({
    required this.malId,
    required this.name,
    required this.status,
    this.totalEpisodes,
    this.episodesWatched = 0,
    this.score,
    this.startedAt,
    this.finishedAt,
    this.finishIsExact = true,
    this.rewatches = 0,
    this.notes,
  });

  final int malId;
  final String name;
  final EntryStatus status;
  final int? totalEpisodes;
  final int episodesWatched;
  final int? score;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  /// False when MAL holds only the year, or the year and month.
  final bool finishIsExact;

  /// Finished watches after the first one.
  final int rewatches;
  final String? notes;
}

/// The titles of a MyAnimeList list file, and how many could not be read.
typedef MalList = ({List<MalTitle> titles, int unread});

const _statusWords = {
  EntryStatus.watching: 'Watching',
  EntryStatus.completed: 'Completed',
  EntryStatus.onHold: 'On-Hold',
  EntryStatus.dropped: 'Dropped',
  EntryStatus.planned: 'Plan to Watch',
};

// each one becomes a row, so a mistyped count must not fill the memory
const _mostRewatches = 999;

/// Reads the list file MyAnimeList exports. A title with no page number or a
/// status MAL does not have is counted, not guessed.
MalList readMalList(String xml) {
  final file = readFlatXml(xml, root: 'myanimelist', items: {'anime', 'manga'});
  if (file == null) throw ListFileRefused(RefusedFile.notAList);
  if (!file.isWhole) throw ListFileRefused(RefusedFile.cutOff);
  final anime = file.items.where((item) => item.name == 'anime').toList();
  if (anime.isEmpty && file.items.isNotEmpty) {
    throw ListFileRefused(RefusedFile.mangaList);
  }
  final titles = <int, MalTitle>{};
  var unread = 0;
  for (final item in anime) {
    final title = _readTitle(item.fields);
    if (title == null) {
      unread++;
    } else {
      titles.putIfAbsent(title.malId, () => title);
    }
  }
  return (titles: titles.values.toList(), unread: unread);
}

MalTitle? _readTitle(Map<String, String> fields) {
  String text(String tag) => fields[tag]?.trim() ?? '';
  int number(String tag) {
    final value = int.tryParse(text(tag)) ?? 0;
    return value < 0 ? 0 : value;
  }

  final malId = number('series_animedb_id');
  final word = _bareWord(text('my_status'));
  final status = _statusWords.entries
      .where((entry) => _bareWord(entry.value) == word)
      .firstOrNull
      ?.key;
  if (malId == 0 || status == null) return null;

  final total = number('series_episodes');
  final watched = number('my_watched_episodes');
  final isRewatching =
      status == EntryStatus.completed && number('my_rewatching') == 1;
  final rewatched = number('my_rewatching_ep');
  final score = number('my_score');
  final finished = _readDate(text('my_finish_date'));
  final notes = text('my_comments');
  return MalTitle(
    malId: malId,
    name: text('series_title').isEmpty
        ? 'MyAnimeList $malId'
        : text('series_title'),
    status: isRewatching ? EntryStatus.rewatching : status,
    totalEpisodes: total == 0 ? null : total,
    // a full count with nothing rewatched yet is the first watch's count
    episodesWatched: !isRewatching
        ? watched
        : rewatched > 0
        ? rewatched
        : total > 0 && watched >= total
        ? 0
        : watched,
    score: score >= 1 && score <= 10 ? score : null,
    startedAt: _readDate(text('my_start_date'))?.date,
    finishedAt: finished?.date,
    finishIsExact: finished?.isExact ?? false,
    rewatches: min(number('my_times_watched'), _mostRewatches),
    notes: notes.isEmpty ? null : notes,
  );
}

// "On-Hold", "On Hold" and "onhold" are all seen in these files
String _bareWord(String word) =>
    word.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

final _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// A date as MAL writes it: 0000-00-00 is none, and a zero month or day is
/// one the user left out. Noon, so a move between time zones keeps the day.
({DateTime date, bool isExact})? _readDate(String text) {
  final parts = _datePattern.firstMatch(text);
  if (parts == null) return null;
  final [year, month, day] = [
    for (var i = 1; i <= 3; i++) int.parse(parts.group(i)!),
  ];
  if (year == 0) return null;
  return (
    date: DateTime(year, month == 0 ? 1 : month, day == 0 ? 1 : day, 12),
    isExact: month > 0 && day > 0,
  );
}

/// The list file MyAnimeList reads, holding [titles]. Fields Konsou does not
/// keep (tags, priority, storage) are left out.
String writeMalList(List<MalTitle> titles) {
  final text = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8" ?>')
    ..writeln('<myanimelist>')
    ..writeln('  <myinfo>')
    ..writeln('    <user_export_type>1</user_export_type>')
    ..writeln('    <user_total_anime>${titles.length}</user_total_anime>')
    ..writeln('  </myinfo>');
  for (final title in titles) {
    final isRewatching = title.status == EntryStatus.rewatching;
    final word =
        _statusWords[isRewatching ? EntryStatus.completed : title.status]!;
    final fields = {
      'series_animedb_id': '${title.malId}',
      'series_title': _wrapText(title.name),
      'series_episodes': '${title.totalEpisodes ?? 0}',
      'my_watched_episodes': '${title.episodesWatched}',
      'my_start_date': _writeDate(title.startedAt),
      'my_finish_date': _writeDate(title.finishedAt),
      'my_score': '${title.score ?? 0}',
      'my_status': word,
      'my_comments': _wrapText(title.notes ?? ''),
      'my_times_watched': '${title.rewatches}',
      'my_rewatching': isRewatching ? '1' : '0',
      'my_rewatching_ep': isRewatching ? '${title.episodesWatched}' : '0',
      // asks MAL to change a title that is already on the list there
      'update_on_import': '1',
    };
    text.writeln('  <anime>');
    for (final MapEntry(key: tag, :value) in fields.entries) {
      text.writeln('    <$tag>$value</$tag>');
    }
    text.writeln('  </anime>');
  }
  text.writeln('</myanimelist>');
  return text.toString();
}

String _writeDate(DateTime? date) {
  if (date == null) return '0000-00-00';
  return date.toIso8601String().substring(0, 10);
}

// characters no xml file may hold, even escaped
final _forbidden = RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]');

String _wrapText(String text) {
  final safe = text
      .replaceAll(_forbidden, '')
      .replaceAll(']]>', ']]]]><![CDATA[>');
  return '<![CDATA[$safe]]>';
}
