import 'entry_status.dart';
import 'library_row.dart';
import 'row_labels.dart';
import 'title_language.dart';
import 'typed_match.dart';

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
    this.malScore,
    this.entry,
    this.pictureUrl,
    this.keptKey,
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

  /// MAL's mean score from the search answer, for a title found online.
  final double? malScore;

  /// The entry itself, for a title on the list: what the Library's panel
  /// shows and edits.
  final LibraryEntry? entry;

  /// The cover's address in MAL's answer, for a title found online that has no
  /// details saved to name it.
  final String? pictureUrl;

  /// The key a title found online keeps once it is added, so the row (and the
  /// panel open on it) is the same row before and after.
  final String? keptKey;

  /// What tells this row from every other: the entry's id, or the MAL page's.
  String get key => keptKey ?? entryId ?? 'm$malId';

  /// The same row under [key].
  QuickRow withKey(String key) => _copy(keptKey: key);

  bool get onList => entryId != null;
  bool get completed => status == EntryStatus.completed;

  /// The same row with the status, episode count and score its entry shows.
  QuickRow withProgress(EntryStatus status, int episodesWatched, int? score) =>
      _copy(
        status: status,
        entry: entry?.withProgress(status, episodesWatched, score),
      );

  /// The same row with whatever is given in place of its own.
  QuickRow _copy({EntryStatus? status, LibraryEntry? entry, String? keptKey}) =>
      QuickRow(
        name: name,
        line: line,
        entryId: entryId,
        malId: malId,
        status: status ?? this.status,
        episodes: episodes,
        airing: airing,
        isScorePending: isScorePending,
        malScore: malScore,
        entry: entry ?? this.entry,
        pictureUrl: pictureUrl,
        keptKey: keptKey ?? this.keptKey,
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

/// A title not on the list, as the quick panel draws one: no progress, no
/// score, and an id of its own that no entry has. Once it is added and the
/// row not read again, [added] is its entry, which the panel then edits.
LibraryRow buildPanelRow(
  QuickRow row, {
  ({String entryId, EntryStatus status, int episodes, int? score})? added,
}) {
  final entry = LibraryEntry(
    entryId: added?.entryId ?? 'm${row.malId}',
    name: row.name,
    status: added?.status ?? EntryStatus.planned,
    episodesWatched: added?.episodes ?? 0,
    score: added?.score,
    addedAt: 0,
    changedAt: 0,
    malId: row.malId,
    episodes: row.episodes,
    airingStatus: row.airing,
    isNotAired: row.airing == 'not_yet_aired',
    malScore: row.malScore,
  );
  return LibraryRow(
    current: entry,
    entryIds: [entry.entryId],
    addedAt: 0,
    changedAt: 0,
  );
}

/// A Quick search row for one of the user's entries.
QuickRow buildQuickRowFromEntry(LibraryEntry entry) {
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
QuickRow buildQuickRowFromPage(
  Map<String, dynamic> page,
  TitleLanguage language,
) {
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
  final picture = page['main_picture'];
  final pictureUrl = picture is Map
      ? (picture['medium'] ?? picture['large']) as String?
      : null;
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
    malScore: (page['mean'] as num?)?.toDouble(),
    pictureUrl: pictureUrl,
  );
}

/// The rows in the order a search shows them: a title equal to the words,
/// then titles that start with them, then titles where each word starts a
/// word of the name, then the loose matches (a typo, a swapped pair); the
/// shorter name first;
/// a title on the list wins a tie. Rows that tie on all of it keep their
/// order.
List<QuickRow> rankQuickRows(String query, List<QuickRow> rows) {
  final typed = query.trim().toLowerCase();
  final words = splitTypedWords(typed);
  // lowered and split once per name, not inside the sort
  _Ranked rank(int index, QuickRow row) {
    final name = row.name.toLowerCase();
    final int kind;
    if (name == typed) {
      kind = 0;
    } else if (name.startsWith(typed)) {
      kind = 1;
    } else {
      final starts = name.split(wordGap);
      final every = words.every(
        (word) => starts.any((start) => start.startsWith(word)),
      );
      kind = every ? 2 : 3;
    }
    return _Ranked(row, index, kind);
  }

  final ranked = [for (final (index, row) in rows.indexed) rank(index, row)]
    ..sort(_Ranked.compare);
  return [for (final one in ranked) one.row];
}

class _Ranked {
  _Ranked(this.row, this.index, this.kind);

  final QuickRow row;
  final int index;
  final int kind;

  static int compare(_Ranked first, _Ranked second) {
    final byKind = first.kind.compareTo(second.kind);
    if (byKind != 0) return byKind;
    final byLength = first.row.name.length.compareTo(second.row.name.length);
    if (byLength != 0) return byLength;
    if (first.row.onList != second.row.onList) return first.row.onList ? -1 : 1;
    return first.index.compareTo(second.index);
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
    this.rankedFor = '',
    this.searching = false,
    this.failed = false,
    this.focus = 0,
    this.hidden = const {},
  });

  final bool open;

  /// What is being searched for, trimmed. Empty shows the recent entries.
  final String query;
  final List<QuickRow> recent;

  /// Every match on the list, and every title found online so far.
  final List<QuickRow> mine;
  final List<QuickRow> online;

  /// The first [quickLimit] of [mine] and [online] together, in the order they
  /// show. Ranked once when either changes, never when it is read nor when
  /// only the words change, so the rows on screen stay still. Only
  /// [copyWith] fills it: a state built with [mine] or [online] and no
  /// [found] shows no rows.
  final List<QuickRow> found;

  /// The words [found] was ranked for: [query] once a new word's rows are in.
  final String rankedFor;

  /// Rows that belong to an older word, still on screen while the new one
  /// waits for its answer.
  bool get waiting => typing && rankedFor != query;

  /// An online search is running. A new word keeps the old rows until the
  /// list's and MAL's arrive together, so the list never blinks empty or pops
  /// in; skeleton rows only hold the space when there is nothing to show yet.
  final bool searching;
  final bool failed;

  /// The highlighted row.
  final int focus;

  /// Entries off the list as the shown entry has it, though the rows were
  /// read with them: a removal waiting on its toast, or one gone for good.
  /// Their rows are left out of [rows].
  final Set<String> hidden;

  bool get typing => query.isNotEmpty;

  /// The rows in order, for moving through them.
  List<QuickRow> get rows => _shownOf(typing ? found : recent, hidden);

  QuickState copyWith({
    bool? open,
    String? query,
    List<QuickRow>? recent,
    List<QuickRow>? mine,
    List<QuickRow>? online,
    bool? searching,
    bool? failed,
    int? focus,
    Set<String>? hidden,
  }) {
    final nextQuery = query ?? this.query;
    final nextHidden = hidden ?? this.hidden;
    final nextMine = mine ?? this.mine;
    final nextOnline = online ?? this.online;
    final reranked = mine != null || online != null;
    final ranked = reranked
        ? rankQuickRows(nextQuery, [
            ...nextMine,
            ...nextOnline,
          ]).take(quickLimit).toList()
        : found;
    var nextFocus = focus ?? this.focus;
    if (focus == null && reranked && nextQuery.isNotEmpty) {
      // the top row stays the top; a row the person moved to keeps it
      nextFocus = 0;
      final before = rows;
      if (this.focus > 0 && this.focus < before.length) {
        final was = before[this.focus];
        final after = _shownOf(ranked, nextHidden);
        var at = after.indexWhere((row) => row.key == was.key);
        // a title ticked from the online rows is an entry now, same MAL page
        if (at < 0 && was.malId != null) {
          at = after.indexWhere((row) => row.malId == was.malId);
        }
        final last = after.isEmpty ? 0 : after.length - 1;
        nextFocus = at >= 0 ? at : this.focus.clamp(0, last);
      }
    } else if (focus == null && hidden != null) {
      // a row hidden or back above the highlight leaves it on its row; a
      // hidden highlighted row hands it to the row after
      final before = rows;
      if (this.focus < before.length) {
        final after = _shownOf(
          nextQuery.isNotEmpty ? ranked : (recent ?? this.recent),
          nextHidden,
        );
        for (final row in before.skip(this.focus)) {
          final at = after.indexWhere((shown) => shown.key == row.key);
          if (at >= 0) {
            nextFocus = at;
            break;
          }
        }
      }
    }
    if (focus == null) {
      final shown = _shownOf(
        nextQuery.isNotEmpty ? ranked : (recent ?? this.recent),
        nextHidden,
      ).length;
      nextFocus = nextFocus.clamp(0, shown == 0 ? 0 : shown - 1);
    }
    return QuickState(
      open: open ?? this.open,
      query: nextQuery,
      recent: recent ?? this.recent,
      mine: nextMine,
      online: nextOnline,
      found: ranked,
      rankedFor: reranked ? nextQuery : rankedFor,
      searching: searching ?? this.searching,
      failed: failed ?? this.failed,
      focus: nextFocus,
      hidden: nextHidden,
    );
  }
}

/// [rows] without the entries in [hidden].
List<QuickRow> _shownOf(List<QuickRow> rows, Set<String> hidden) =>
    hidden.isEmpty
    ? rows
    : [
        for (final row in rows)
          if (!hidden.contains(row.entryId)) row,
      ];
