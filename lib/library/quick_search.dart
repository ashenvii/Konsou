import 'entry_status.dart';
import 'library_row.dart';
import 'row_labels.dart';
import 'title_language.dart';

/// Rows shown at first, before Show more.
const quickFirst = 8;

/// How many more rows one Show more adds, and how many one online page holds.
const quickPage = 10;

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

  bool get onList => entryId != null;
  bool get completed => status == EntryStatus.completed;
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
/// then titles that start with them, then the rest; the shorter name first;
/// a title on the list wins a tie. Rows that tie on all of it keep their
/// order.
List<QuickRow> rankQuickRows(String query, List<QuickRow> rows) {
  final typed = query.trim().toLowerCase();
  int kind(QuickRow row) {
    final name = row.name.toLowerCase();
    if (name == typed) return 0;
    return name.startsWith(typed) ? 1 : 2;
  }

  final order = {for (final (index, row) in rows.indexed) row: index};
  return [...rows]..sort((a, b) {
    final byKind = kind(a).compareTo(kind(b));
    if (byKind != 0) return byKind;
    final byLength = a.name.length.compareTo(b.name.length);
    if (byLength != 0) return byLength;
    if (a.onList != b.onList) return a.onList ? -1 : 1;
    return order[a]!.compareTo(order[b]!);
  });
}

/// Quick search's state: the words, the results, focus, paging.
class QuickState {
  const QuickState({
    this.open = false,
    this.query = '',
    this.recent = const [],
    this.mine = const [],
    this.online = const [],
    this.shown = quickFirst,
    this.searching = false,
    this.paging = false,
    this.onlineMore = false,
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

  /// How many ranked rows show.
  final int shown;

  /// An online search is running, so skeleton rows hold the space.
  final bool searching;

  /// The running search is for the next page, so the rows already shown stay
  /// and skeleton rows follow them. A new word keeps the old rows until its
  /// own arrive, with no skeletons, so the list never blinks empty.
  final bool paging;

  /// More online results can be asked for.
  final bool onlineMore;
  final bool failed;

  /// The highlighted row; one past the last row is the Show more row.
  final int focus;

  bool get typing => query.isNotEmpty;

  /// Every result, list and online together, in the order they show.
  List<QuickRow> get ranked => rankQuickRows(query, [...mine, ...online]);

  /// The rows in order, for moving through them.
  List<QuickRow> get rows => typing ? ranked.take(shown).toList() : recent;

  /// Nothing more is offered while a search is still coming in.
  bool get hasMore =>
      typing && !searching && (ranked.length > shown || onlineMore);

  /// The rows plus Show more, if it shows.
  int get itemCount => rows.length + (hasMore ? 1 : 0);

  QuickState copyWith({
    bool? open,
    String? query,
    List<QuickRow>? recent,
    List<QuickRow>? mine,
    List<QuickRow>? online,
    int? shown,
    bool? searching,
    bool? paging,
    bool? onlineMore,
    bool? failed,
    int? focus,
  }) => QuickState(
    open: open ?? this.open,
    query: query ?? this.query,
    recent: recent ?? this.recent,
    mine: mine ?? this.mine,
    online: online ?? this.online,
    shown: shown ?? this.shown,
    searching: searching ?? this.searching,
    paging: paging ?? this.paging,
    onlineMore: onlineMore ?? this.onlineMore,
    failed: failed ?? this.failed,
    focus: focus ?? this.focus,
  );
}
