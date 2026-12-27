import 'entry_status.dart';
import 'library_filter.dart';
import 'library_row.dart';
import 'row_labels.dart';
import 'search_filter.dart';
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

/// The titles of the list a phone's search shows over the ones found online;
/// a row under them shows the rest.
const listedLimit = 6;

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
    this.page,
    this.batch = 0,
    this.under,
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

  /// What MAL says of a title found online, which the filters read. A title
  /// added from the search keeps it.
  final LibraryEntry? page;

  /// Which answer of MAL's it came in, so a later one never lands above it,
  /// and the heading that answer stands under, if it has one of its own.
  final int batch;
  final String? under;

  /// What tells this row from every other: the entry's id, or the MAL page's.
  String get key => keptKey ?? entryId ?? 'm$malId';

  /// The same row where [found] stood, the title before it was added.
  QuickRow inPlaceOf(QuickRow found) => _copy(
    keptKey: found.key,
    page: found.page,
    batch: found.batch,
    under: found.under,
  );

  /// Whether it passes [filter]. A title added from the search goes by what it
  /// was found as, unless only the list's own are asked for.
  bool passes(LibraryFilter filter, bool Function(LibraryRow row) test) {
    final facts = isListedRow(this, filter) ? entry : page ?? entry;
    return facts == null ? filter.isEmpty : test(_wrap(facts));
  }

  bool get onList => entryId != null;
  bool get completed => status == EntryStatus.completed;

  /// The same row with the status, episode count and score its entry shows.
  QuickRow withProgress(EntryStatus status, int episodesWatched, int? score) =>
      _copy(
        status: status,
        entry: entry?.withProgress(status, episodesWatched, score),
      );

  /// The same row with whatever is given in place of its own.
  QuickRow _copy({
    EntryStatus? status,
    LibraryEntry? entry,
    String? keptKey,
    LibraryEntry? page,
    int? batch,
    String? under,
  }) => QuickRow(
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
    page: page ?? this.page,
    batch: batch ?? this.batch,
    under: under ?? this.under,
  );

  /// The row as the Library's panel takes it, for a title on the list.
  LibraryRow? get libraryRow => switch (entry) {
    final entry? => _wrap(entry),
    null => null,
  };
}

LibraryRow _wrap(LibraryEntry entry) => LibraryRow(
  current: entry,
  entryIds: [entry.entryId],
  addedAt: entry.addedAt,
  changedAt: entry.changedAt,
);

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
  return _wrap(entry);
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

List<String> _readNames(Object? list) => [
  if (list is List)
    for (final one in list)
      if (one is Map && one['name'] is String) one['name'] as String,
];

/// A title MAL found, as a row for a title not on the list. [batch] and
/// [under] are the row's, [findReasons] says why it suits the user.
QuickRow buildQuickRowFromPage(
  Map<String, dynamic> page,
  TitleLanguage language, {
  int batch = 0,
  String? under,
  List<String> Function(int malId, List<String> studios)? findReasons,
}) {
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
  final notAired = airing == 'not_yet_aired';
  final malId = page['id'] as int;
  final malScore = (page['mean'] as num?)?.toDouble();
  final studios = _readNames(page['studios']);
  final season = page['start_season'];
  return QuickRow(
    name: name,
    line: formatTypeWhen(mediaType, startDate, notAired: notAired),
    malId: malId,
    episodes: episodes,
    airing: airing,
    malScore: malScore,
    pictureUrl: pictureUrl,
    batch: batch,
    under: under,
    page: LibraryEntry(
      entryId: 'm$malId',
      name: name,
      status: EntryStatus.planned,
      episodesWatched: 0,
      addedAt: 0,
      changedAt: 0,
      isListed: false,
      malId: malId,
      malScore: malScore,
      episodes: episodes,
      mediaType: mediaType,
      startDate: startDate,
      isNotAired: notAired,
      airingStatus: airing,
      season: season is Map ? season['season'] as String? : null,
      genres: _readNames(page['genres']),
      studios: studios,
      source: page['source'] as String?,
      ageRating: page['rating'] as String?,
      secondsPerEpisode: page['average_episode_duration'] as int?,
      members: page['num_list_users'] as int?,
      forYou: findReasons?.call(malId, studios) ?? const [],
    ),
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

/// Whether [filter] leaves only titles on the list.
bool isListOnly(LibraryFilter filter) {
  final list = filter.pickedIn(FilterField.list);
  return list.length == 1 && list.contains(onYourList);
}

/// Whether [row] stands under the list's own heading on a phone. A title
/// added from the search stays where it was found, so it does not jump away
/// from the finger that added it.
bool isListedRow(QuickRow row, LibraryFilter filter) =>
    row.onList && (row.keptKey == null || isListOnly(filter));

/// The rows as a phone shows them: what [filter] keeps of the list, then of
/// the rest, each in [order]. The list gives [listedLimit] at most, unless it
/// is all that is asked for; `listed` is how many it has. Of the rest a later
/// answer of MAL's always follows an earlier one, so no row on screen moves.
({List<QuickRow> rows, int listed}) groupQuickRows(
  String query,
  List<QuickRow> rows,
  LibraryFilter filter,
  SearchOrder order,
) {
  final test = buildFilterTest(filter);
  final listed = <QuickRow>[];
  final rest = <QuickRow>[];
  for (final row in rows) {
    if (!row.passes(filter, test)) continue;
    (isListedRow(row, filter) ? listed : rest).add(row);
  }
  List<QuickRow> sort(List<QuickRow> rows) {
    if (order == SearchOrder.top && query.isNotEmpty) {
      return rankQuickRows(query, rows);
    }
    final places = {for (final (index, row) in rows.indexed) row: index};
    return rows..sort((first, second) {
      final byBatch = first.batch.compareTo(second.batch);
      if (byBatch != 0) return byBatch;
      final one = first.page ?? first.entry;
      final other = second.page ?? second.entry;
      final byOrder = one == null || other == null
          ? 0
          : compareFound(order, one, other);
      return byOrder != 0 ? byOrder : places[first]!.compareTo(places[second]!);
    });
  }

  return (
    rows: [
      ...isListOnly(filter) ? sort(listed) : sort(listed).take(listedLimit),
      ...sort(rest),
    ],
    listed: listed.length,
  );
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
    this.filter = const LibraryFilter(),
    this.order = SearchOrder.top,
    this.grouped = false,
    this.listed = 0,
    this.lookedAt = 0,
    this.looking = false,
    this.canLookFurther = false,
    this.browses = false,
  });

  final bool open;

  /// What is being searched for, trimmed. Empty shows the recent entries.
  final String query;
  final List<QuickRow> recent;

  /// Every match on the list, and every title found online so far.
  final List<QuickRow> mine;
  final List<QuickRow> online;

  /// The first [quickLimit] of [mine] and [online] together, in the order they
  /// show, or [groupQuickRows] of them once [grouped]. Ranked once when either
  /// or the filter changes, never when it is read nor when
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

  /// What the rows are narrowed to and how they are ordered; only a phone's
  /// search has the keys for it so far.
  final LibraryFilter filter;
  final SearchOrder order;

  /// The list's own titles stand apart, before all anime, as on a phone.
  final bool grouped;

  /// How many of the list's own titles [found] was picked from, on a phone.
  final int listed;

  /// How many titles of MAL's lists were gone through for the filters, whether
  /// more are on their way, and whether there are more to ask for.
  final int lookedAt;
  final bool looking;
  final bool canLookFurther;

  /// It shows all anime with nothing asked for, as Discover does.
  final bool browses;

  bool get typing => query.isNotEmpty;

  /// How many of [found] are not among the list's own.
  int get foundOnline => found.where((row) => !isListedRow(row, filter)).length;

  /// Something is asked for, by words or by filters; else the recent titles
  /// show.
  bool get asking =>
      browses || typing || !filter.isEmpty || order != SearchOrder.top;

  /// The rows in order, for moving through them.
  List<QuickRow> get rows => _rowsOf(asking, found, recent, hidden);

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
    LibraryFilter? filter,
    SearchOrder? order,
    int? lookedAt,
    bool? looking,
    bool? canLookFurther,
  }) {
    final nextQuery = query ?? this.query;
    final nextHidden = hidden ?? this.hidden;
    final nextMine = mine ?? this.mine;
    final nextOnline = online ?? this.online;
    final nextFilter = filter ?? this.filter;
    final nextOrder = order ?? this.order;
    final nextAsking =
        browses ||
        nextQuery.isNotEmpty ||
        !nextFilter.isEmpty ||
        nextOrder != SearchOrder.top;
    final reranked = mine != null || online != null;
    var ranked = found;
    var nextListed = listed;
    if (reranked || filter != null || order != null) {
      final all = [...nextMine, ...nextOnline];
      if (grouped) {
        final shown = groupQuickRows(nextQuery, all, nextFilter, nextOrder);
        ranked = shown.rows;
        nextListed = shown.listed;
      } else {
        ranked = rankQuickRows(nextQuery, all).take(quickLimit).toList();
      }
    }
    List<QuickRow> shownNext() =>
        _rowsOf(nextAsking, ranked, recent ?? this.recent, nextHidden);
    var nextFocus = focus ?? this.focus;
    if (focus == null && reranked && nextQuery.isNotEmpty) {
      // the top row stays the top; a row the person moved to keeps it
      nextFocus = 0;
      final before = rows;
      if (this.focus > 0 && this.focus < before.length) {
        final was = before[this.focus];
        final after = shownNext();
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
        final after = shownNext();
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
      final shown = shownNext().length;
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
      filter: nextFilter,
      order: nextOrder,
      grouped: grouped,
      listed: nextListed,
      lookedAt: lookedAt ?? this.lookedAt,
      looking: looking ?? this.looking,
      canLookFurther: canLookFurther ?? this.canLookFurther,
      browses: browses,
    );
  }
}

// the rows found or picked before, without the entries in [hidden]; those
// found went through the filter as they were ranked
List<QuickRow> _rowsOf(
  bool asking,
  List<QuickRow> found,
  List<QuickRow> recent,
  Set<String> hidden,
) {
  final rows = asking ? found : recent;
  return hidden.isEmpty
      ? rows
      : [
          for (final row in rows)
            if (!hidden.contains(row.entryId)) row,
        ];
}
