import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/countdown.dart';
import '../design/timings.dart';
import '../detail/streamer_mode.dart';
import '../detail/title_details.dart';
import '../discover/liked_titles.dart';
import '../discover/shelf.dart';
import '../library/entry_status.dart';
import '../library/library_row.dart';
import '../library/load_library.dart';
import '../library/quick_search.dart';
import '../library/search_filter.dart';
import '../library/title_language.dart';
import '../mal/detail_request.dart' show browseFields;
import '../mal/read_franchise.dart';
import '../mal/saved_list.dart';
import '../mal/search_request.dart' show listPageSize;
import '../net/log.dart';
import 'providers.dart';
import 'quick_search_providers.dart';

part 'discover_providers.g.dart';

/// The ranked lists of Discover's Top 10.
enum TopList {
  allTime('All time', 'all'),
  airing('Airing', 'airing'),
  movies('Movies', 'movie');

  const TopList(this.label, this.ranking);

  final String label;

  /// MAL's name for it.
  final String ranking;
}

/// The list Top 10 is on.
@Riverpod(keepAlive: true)
class TopListChoice extends _$TopListChoice {
  @override
  TopList build() => TopList.allTime;

  void pick(TopList list) => state = list;
}

/// One of MAL's lists as Discover shows it: what is saved first, then what MAL
/// says now.
class MalListState {
  const MalListState({
    this.rows,
    this.fetchedAt,
    this.asking = true,
    this.failed = false,
  });

  /// Null while there is nothing to show yet.
  final List<QuickRow>? rows;
  final DateTime? fetchedAt;
  final bool asking;

  /// MAL could not be reached the last time.
  final bool failed;
}

/// MAL's words for the titles in Discover's lists that are not saved each on
/// its own. One that is added has its page saved first, so its entry has its
/// type and cover from the start.
@Riverpod(keepAlive: true)
class FoundTitles extends _$FoundTitles {
  final _pages = <int, Map<String, dynamic>>{};

  @override
  void build() {}

  void note(List<Map<String, dynamic>> pages) {
    for (final page in pages) {
      _pages[page['id'] as int] = page;
    }
  }

  /// Puts [row] on the list with [status].
  Future<void> add(QuickRow row, EntryStatus status) async {
    final page = _pages[row.malId];
    if (page != null) {
      try {
        await ref.read(servicesProvider).matching?.searchRequest.savePages([
          page,
        ], fields: browseFields);
      } catch (error, stack) {
        // it is fetched again once it is on the list
        logError('discover', 'title not saved', error, stack);
      }
    }
    await addFoundTitle(ref, row, status);
  }
}

/// How old a list gets before MAL is asked again.
const _listAge = Duration(hours: 12);

// what is shown of a ranked list, with some over for titles left out
const _topAsked = 20;

/// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
/// list or a season. Adult titles are left out; a search still finds them.
@Riverpod(keepAlive: true)
class MalList extends _$MalList {
  @override
  MalListState build(SearchSource source) {
    unawaited(Future(_open));
    return const MalListState();
  }

  String get _name => switch (source) {
    RankedSource(:final ranking) => ranking,
    SeasonSource(:final seasons) => [
      for (final season in seasons) formatAnimeSeason(season),
    ].join(', '),
    _ => throw ArgumentError.value(source, 'source'),
  };

  Future<void>? _running;

  /// Done once the list is in, or could not be had.
  Future<void> get settled async {
    // the first read begins after the build
    await Future<void>(() {});
    await _running;
  }

  Future<void> _open() => _running ??= _read().whenComplete(() {
    _running = null;
  });

  /// The list came up again: asks MAL when it is old, or did not answer.
  Future<void> refresh() async {
    final fetchedAt = state.fetchedAt;
    if (state.asking ||
        !state.failed &&
            fetchedAt != null &&
            DateTime.now().difference(fetchedAt) < _listAge) {
      return;
    }
    await _open();
  }

  Future<void> _read() async {
    if (!ref.mounted) return;
    final services = ref.read(servicesProvider);
    final details = services.databases.details;
    try {
      final language = await readTitleLanguage(services.databases.record);
      var fetchedAt = state.fetchedAt;
      var rows = state.rows;
      if (rows == null) {
        final saved = await readSavedList(details, _name);
        if (!ref.mounted) return;
        if (saved != null) {
          fetchedAt = saved.fetchedAt;
          rows = _buildRows(saved.titles, language);
          if (DateTime.now().difference(saved.fetchedAt) < _listAge) {
            state = MalListState(
              rows: rows,
              fetchedAt: fetchedAt,
              asking: false,
            );
            return;
          }
        }
      }
      state = MalListState(rows: rows, fetchedAt: fetchedAt);
      final pages = await _ask();
      if (!ref.mounted) return;
      if (pages == null) {
        state = MalListState(
          rows: rows,
          fetchedAt: fetchedAt,
          asking: false,
          failed: true,
        );
        return;
      }
      final now = DateTime.now();
      state = MalListState(
        rows: _buildRows(pages, language),
        fetchedAt: now,
        asking: false,
      );
      await saveList(details, _name, pages, now: now);
    } catch (error, stack) {
      logError('discover', 'list not read', error, stack);
      if (!ref.mounted || !state.asking) return;
      state = MalListState(
        rows: state.rows,
        fetchedAt: state.fetchedAt,
        asking: false,
        failed: true,
      );
    }
  }

  Future<List<Map<String, dynamic>>?> _ask() async {
    final request = ref.read(servicesProvider).matching?.searchRequest;
    if (request == null) return null;
    bool wanted() => ref.mounted;
    switch (source) {
      case RankedSource(:final ranking):
        return request.listRanked(
          ranking,
          // the most watched are narrowed to what suits the user
          limit: ranking == popularRanking ? listPageSize : _topAsked,
          wanted: wanted,
        );
      case SeasonSource(seasons: [final season]):
        final all = await request.listSeason(
          season.year,
          getSeasonName(season),
          wanted: wanted,
        );
        return all == null ? null : filterBegan(all, season);
      case _:
        return null;
    }
  }

  List<QuickRow> _buildRows(
    List<Map<String, dynamic>> pages,
    TitleLanguage language,
  ) {
    ref.read(foundTitlesProvider.notifier).note(pages);
    ref.read(hiddenTitlesProvider.notifier).addFound([
      for (final page in pages)
        if (adultMarks.contains(page['nsfw'])) page['id'] as int,
    ]);
    // MAL may say a title twice; two cards with one key break the page
    final seen = <int>{};
    return [
      for (final page in pages)
        if (page['nsfw'] != 'black' && seen.add(page['id'] as int))
          buildQuickRowFromPage(page, language),
    ];
  }
}

/// Discover's For you: its shelves so far, whether more are on their way, and
/// what kept them away.
class ForYouState {
  const ForYouState({
    this.shelves = const [],
    this.asking = true,
    this.failed = false,
    this.knowsYou = false,
  });

  final List<Shelf> shelves;
  final bool asking;

  /// MAL could not be reached for some of it.
  final bool failed;

  /// The list says something of what the user likes.
  final bool knowsYou;

  ForYouState _with({List<Shelf>? shelves, bool? asking, bool? failed}) =>
      ForYouState(
        shelves: shelves ?? this.shelves,
        asking: asking ?? this.asking,
        failed: failed ?? this.failed,
        knowsYou: knowsYou,
      );
}

// two shelves after titles the user likes, looked for behind at most this
// many of them, and no shelf with fewer titles than fill a phone's width
const _afterShelves = 2;
const _askedLiked = 5;
const _leastOnShelf = 3;
const _mostOnShelf = 15;

/// The shelves of For you. They are laid out as the page comes up and stay
/// until it does again, so a title added from one keeps its place.
@Riverpod(keepAlive: true)
class ForYou extends _$ForYou {
  var _run = 0;

  @override
  ForYouState build() {
    final services = ref.watch(servicesProvider);
    // a card fetches the title it shows; what came in is read in one go
    final reload = Countdown(onDone: () => unawaited(_readAgain()));
    final listener = services.screenDataChanged.listen((_) {
      if (!reload.running) reload.start(Timings.screenReloadGap);
    });
    ref.onDispose(() {
      _run++;
      reload.dispose();
      listener.cancel();
    });
    return const ForYouState();
  }

  /// The page came up: lays the shelves out again. Those before stay on
  /// screen until the new ones are in.
  Future<void> open() async {
    final run = ++_run;
    bool gone() => !ref.mounted || run != _run;
    final first = state.shelves.isEmpty;
    state = state._with(asking: true, failed: false);
    try {
      final databases = ref.read(servicesProvider).databases;
      final language = await readTitleLanguage(databases.record);
      final entries = await loadLibraryEntries(databases, language);
      if (gone()) return;
      final liked = [
        for (final entry in orderLiked(entries, DateTime.now()))
          if (entry.ageRating != 'rx') entry,
      ];
      final studios = findLikedStudios(entries);
      final shelves = <Shelf>[];
      // on the list, or on a shelf already
      final taken = {for (final entry in entries) ?entry.malId};
      var failed = false;
      void show({bool asking = true}) {
        // the first time each shelf shows as it comes
        if (!first && asking) return;
        state = ForYouState(
          shelves: [...shelves],
          asking: asking,
          failed: failed,
          knowsYou: liked.isNotEmpty || studios.isNotEmpty,
        );
      }

      show();
      for (final entry in liked.take(_askedLiked)) {
        final (:shelf, :reached) = await _buildAfter(entry, language, taken);
        if (gone()) return;
        failed |= !reached;
        if (shelf == null) continue;
        shelves.add(shelf);
        taken.addAll([for (final row in shelf.rows) row.malId!]);
        show();
        if (shelves.length == _afterShelves) break;
      }

      final list = malListProvider(const RankedSource(popularRanking));
      final popular = ref.read(list.notifier);
      final MalListState(rows: kept, :asking) = ref.read(list);
      if (kept != null) {
        unawaited(popular.refresh());
      } else {
        await (asking ? popular.settled : popular.refresh());
        if (gone()) return;
      }
      final MalListState(:rows, failed: listFailed) = ref.read(list);
      failed |= listFailed;
      final byStudio = [
        for (final row in rows ?? const <QuickRow>[])
          if (!taken.contains(row.malId) &&
              row.page!.studios.any(studios.contains))
            row,
      ].take(_mostOnShelf).toList();
      if (byStudio.length >= _leastOnShelf) {
        shelves.add(StudioShelf(byStudio, studios: studios));
        taken.addAll([for (final row in byStudio) row.malId!]);
      }
      final rest = [
        for (final row in rows ?? const <QuickRow>[])
          if (!taken.contains(row.malId)) row,
      ].take(_mostOnShelf).toList();
      if (rest.isNotEmpty) shelves.add(PopularShelf(rest));
      show(asking: false);
      // a card may have fetched its title while the rest was asked for
      await _readAgain();
    } catch (error, stack) {
      logError('discover', 'shelves not read', error, stack);
      if (!gone()) state = state._with(asking: false, failed: true);
    }
  }

  // the shelf after [liked], null when MAL says too little that is new, and
  // whether MAL was there to ask
  Future<({Shelf? shelf, bool reached})> _buildAfter(
    LibraryEntry liked,
    TitleLanguage language,
    Set<int> taken,
  ) async {
    final services = ref.read(servicesProvider);
    final malId = liked.malId!;
    Future<TitleDetails?> read() =>
        readTitleDetails(services.databases, malId, language);
    var details = await read();
    var reached = true;
    // only a title page's fetch has them
    if (details == null || !details.isFull) {
      final outcome = await services.detailRequest?.fetch(
        malId,
        lane: Lane.page,
        full: true,
        wanted: () => ref.mounted,
      );
      reached = outcome != null && !outcome.didFail;
      if (reached) details = await read();
    }
    final titles = [
      for (final title in details?.recommendations ?? const <LinkedTitle>[])
        if (!taken.contains(title.malId)) title,
    ].take(_mostOnShelf).toList();
    if (titles.length < _leastOnShelf) return (shelf: null, reached: reached);
    final rows = await _readRows([
      for (final title in titles)
        QuickRow(
          malId: title.malId,
          name: title.name,
          line: '',
          pictureUrl: title.pictureUrl,
        ),
    ], language);
    return (
      shelf: AfterShelf(
        rows,
        liked: liked,
        users: {for (final title in titles) title.malId: ?title.note},
      ),
      reached: reached,
    );
  }

  // [rows] with what is saved of each. Those with nothing saved stay as they
  // are, and their cards fetch it while they show
  Future<List<QuickRow>> _readRows(
    List<QuickRow> rows,
    TitleLanguage language,
  ) async {
    final saved = await readSavedPages(ref.read(servicesProvider).databases, [
      for (final row in rows)
        if (row.page == null) row.malId!,
    ]);
    return [
      for (final row in rows)
        switch (saved[row.malId]) {
          final page? => buildQuickRowFromPage(page, language),
          null => row,
        },
    ];
  }

  Future<void> _readAgain() async {
    final run = _run;
    if (!ref.mounted ||
        !state.shelves.any((shelf) => shelf.rows.any(isLoadingRow))) {
      return;
    }
    final record = ref.read(servicesProvider).databases.record;
    final language = await readTitleLanguage(record);
    final shelves = [
      for (final shelf in state.shelves)
        shelf.withRows(await _readRows(shelf.rows, language)),
    ];
    // laid out anew meanwhile, from the same saved titles
    if (!ref.mounted || run != _run || shelves.length != state.shelves.length) {
      return;
    }
    state = state._with(shelves: shelves);
  }
}

/// Whether nothing but a name is known of [row] yet.
bool isLoadingRow(QuickRow row) => row.page == null && row.entry == null;
