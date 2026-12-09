import 'entry_status.dart';
import 'library_row.dart';
import 'row_labels.dart';
import 'title_language.dart';

/// Rows Quick search shows, best first. The list never grows: more than this
/// is what Browse is for.
const quickLimit = 10;

/// Skeleton rows that hold the space before the first results arrive.
const quickSkeletons = 5;

/// How many titles are asked of the source in the one request, so that after
/// the titles already on the list are dropped there are still enough to fill
/// [quickLimit].
const quickFetch = 20;

/// One result in Quick search: an entry on the list, or a title found online.
class QuickRow {
  const QuickRow({
    required this.name,
    required this.line,
    this.entryId,
    this.malId,
    this.status,
    this.episodes,
    this.airing,
    this.isScorePending = false,
    this.entry,
  });

  final String name;

  /// The small line under the name.
  final String line;

  /// Set for a title on the list.
  final String? entryId;
  final int? malId;

  /// Set for a title on the list.
  final EntryStatus? status;
  final int? episodes;

  /// MAL's airing status of a title found online.
  final String? airing;

  /// Details saved, but MAL's score not asked for yet.
  final bool isScorePending;

  /// The entry itself, for a title on the list: what the Library's panel
  /// shows and edits.
  final LibraryEntry? entry;

  bool get onList => entryId != null;
  bool get completed => status == EntryStatus.completed;

  /// The same row with an edit not saved yet showing.
  QuickRow withProgress(EntryStatus status, int episodesWatched) => QuickRow(
    name: name,
    line: line,
    entryId: entryId,
    malId: malId,
    status: status,
    episodes: episodes,
    airing: airing,
    isScorePending: isScorePending,
    entry: entry?.withProgress(status, episodesWatched),
  );

  /// The row as the Library's panel takes it, for a title on the list.
  LibraryRow? get libraryRow {
    final entry = this.entry;
    return entry == null
        ? null
        : LibraryRow(
            current: entry,
            entryIds: [entry.entryId],
            addedAt: entry.addedAt,
            changedAt: entry.changedAt,
          );
  }
}

/// A Quick search row for one of the user's entries.
QuickRow quickRowFromEntry(LibraryEntry entry) {
  return QuickRow(
    name: formatTitle(entry.name),
    line: entry.malId == null
        ? 'Not linked'
        : formatTypeWhen(
            entry.mediaType,
            entry.startDate,
            notAired: entry.isNotAired,
          ),
    entryId: entry.entryId,
    malId: entry.malId,
    status: entry.status,
    episodes: entry.episodes,
    isScorePending: entry.scorePending,
    entry: entry,
  );
}

/// A title MAL found, as a row for a title not on the list.
QuickRow quickRowFromPage(Map<String, dynamic> page, TitleLanguage language) {
  final alternatives = page['alternative_titles'] as Map?;
  final name =
      orderTitles(
        language,
        romaji: page['title'] as String?,
        english: alternatives?['en'] as String?,
        japanese: alternatives?['ja'] as String?,
      ).firstOrNull ??
      '';
  final given = page['num_episodes'] as int?;
  final episodes = given != null && given > 0 ? given : null;
  final mediaType = page['media_type'] as String?;
  final startDate = page['start_date'] as String?;
  final airing = page['status'] as String?;
  return QuickRow(
    name: name,
    line: formatTypeWhen(
      mediaType,
      startDate,
      notAired: airing == 'not_yet_aired',
    ),
    malId: page['id'] as int,
    episodes: episodes,
    airing: airing,
  );
}

/// The rows in the order a search shows them: a title equal to the words,
/// then titles that start with them, then titles where each word starts a
/// word of the name, then the loose matches (a typo, a swapped pair); the
/// shorter name first;
/// a title on the list wins a tie. Rows that tie on all of it keep their
/// order. With [limit], only the first [limit] rows are found, without
/// sorting the rest.
List<QuickRow> rankQuickRows(String query, List<QuickRow> rows, {int? limit}) {
  final typed = query.trim().toLowerCase();
  final words = [
    for (final word in typed.split(_spaces))
      if (word.isNotEmpty) word,
  ];
  // each name is lowered and split once here, not inside the comparison
  _Ranked rank(int index, QuickRow row) {
    final name = row.name.toLowerCase();
    final int kind;
    if (name == typed) {
      kind = 0;
    } else if (name.startsWith(typed)) {
      kind = 1;
    } else {
      final starts = name.split(_nameSplit);
      final every = words.every(
        (word) => starts.any((start) => start.startsWith(word)),
      );
      kind = every ? 2 : 3;
    }
    return _Ranked(row, index, kind);
  }

  if (limit == null || limit >= rows.length) {
    final all = [for (final (index, row) in rows.indexed) rank(index, row)]
      ..sort(_Ranked.compare);
    return [for (final ranked in all) ranked.row];
  }
  final best = <_Ranked>[];
  for (final (index, row) in rows.indexed) {
    final candidate = rank(index, row);
    if (best.length == limit && _Ranked.compare(candidate, best.last) >= 0) {
      continue;
    }
    var at = best.length;
    while (at > 0 && _Ranked.compare(candidate, best[at - 1]) < 0) {
      at--;
    }
    best.insert(at, candidate);
    if (best.length > limit) best.removeLast();
  }
  return [for (final ranked in best) ranked.row];
}

final _spaces = RegExp(r'\s+');
final _nameSplit = RegExp(r"[\s:'-]+");

class _Ranked {
  _Ranked(this.row, this.index, this.kind);

  final QuickRow row;
  final int index;
  final int kind;

  static int compare(_Ranked a, _Ranked b) {
    final byKind = a.kind.compareTo(b.kind);
    if (byKind != 0) return byKind;
    final byLength = a.row.name.length.compareTo(b.row.name.length);
    if (byLength != 0) return byLength;
    if (a.row.onList != b.row.onList) return a.row.onList ? -1 : 1;
    return a.index.compareTo(b.index);
  }
}

/// Quick search's state: the words, the results, focus, paging.
class QuickState {
  const QuickState({
    this.open = false,
    this.query = '',
    this.recent = const [],
    this.mine = const [],
    this.online = const [],
    this.found = const [],
    this.searching = false,
    this.failed = false,
    this.focus = 0,
  });

  final bool open;

  /// What is being searched for, trimmed. Empty shows the recent entries.
  final String query;
  final List<QuickRow> recent;

  /// Every match on the list, and every title found online so far.
  final List<QuickRow> mine;
  final List<QuickRow> online;

  /// The first [quickLimit] of [mine] and [online] together, in the order they
  /// show. Ranked once when either changes, never when it is read.
  final List<QuickRow> found;

  /// An online search is running. A new word keeps the old rows until its own
  /// arrive, so the list never blinks empty; skeleton rows only hold the
  /// space when there is nothing to show yet.
  final bool searching;
  final bool failed;

  /// The highlighted row.
  final int focus;

  bool get typing => query.isNotEmpty;

  /// The rows in order, for moving through them.
  List<QuickRow> get rows => typing ? found : recent;

  QuickState copyWith({
    bool? open,
    String? query,
    List<QuickRow>? recent,
    List<QuickRow>? mine,
    List<QuickRow>? online,
    bool? searching,
    bool? failed,
    int? focus,
  }) {
    final nextQuery = query ?? this.query;
    final nextMine = mine ?? this.mine;
    final nextOnline = online ?? this.online;
    final reranked = query != null || mine != null || online != null;
    return QuickState(
      open: open ?? this.open,
      query: nextQuery,
      recent: recent ?? this.recent,
      mine: nextMine,
      online: nextOnline,
      found: reranked
          ? rankQuickRows(nextQuery, [
              ...nextMine,
              ...nextOnline,
            ], limit: quickLimit)
          : found,
      searching: searching ?? this.searching,
      failed: failed ?? this.failed,
      focus: focus ?? this.focus,
    );
  }
}
