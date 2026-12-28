import 'dart:async';
import 'dart:ui' show VoidCallback;

import 'package:flutter/foundation.dart'
    show ValueNotifier, protected, setEquals;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/touch_target.dart';
import '../design/timings.dart';
import '../detail/streamer_mode.dart';
import '../library/earlier_titles.dart';
import '../library/entry_status.dart';
import '../library/library_filter.dart';
import '../library/library_row.dart';
import '../library/load_library.dart';
import '../library/quick_search.dart';
import '../library/search_filter.dart';
import '../library/title_language.dart';
import '../mal/detail_request.dart' show browseFields;
import '../mal/matching.dart';
import '../mal/read_franchise.dart';
import '../mal/search_request.dart';
import '../net/log.dart';
import '../search/entry_search.dart';
import 'discover_tab.dart';
import 'library_providers.dart';
import 'providers.dart';
import 'shown_entries.dart';

part 'quick_search_providers.g.dart';

/// The entry of [row] as [shown] has it: by its entry, or by its MAL title
/// for a title found online, which shows on the list the moment its add is
/// saved. Null until the map is read.
ShownValues? findShownRow(ShownEntries? shown, QuickRow row) {
  final entryId = row.entryId;
  if (shown == null) return null;
  if (entryId != null) {
    final entry = row.entry;
    return shown.findEntry(
      entryId,
      own: entry == null
          ? null
          : (
              entryId: entryId,
              status: entry.status,
              episodes: entry.episodesWatched,
              score: entry.score,
            ),
    );
  }
  final malId = row.malId;
  return malId == null ? null : shown.findTitle(malId);
}

/// Adds [row], a title found online, to the list with [status].
Future<void> addFoundTitle(Ref ref, QuickRow row, EntryStatus status) => ref
    .read(entryActionsProvider)
    .add(
      EarlierTitle(
        malId: row.malId!,
        name: row.name,
        isExtra: false,
        episodes: row.episodes,
      ),
      status,
      airing: row.airing,
    );

/// How many titles found online a search with filters is after before it stops
/// asking for more, and how many it goes through at most to get them.
const _wantedRows = 24;
const _lookMost = 3000;

/// How many times it asks for that at most, since an old season has only a
/// few titles.
const _askMost = 12;

/// Quick search, and the whole search on a phone.
@Riverpod(keepAlive: true)
class QuickSearch extends _$QuickSearch with TitleSearch {
  @override
  ProviderListenable<QuickState> get provider => quickSearchProvider;

  @override
  QuickState build() => startSearch(const QuickState());

  /// Opens with [words] already asked for, as another page hands them over.
  Future<void> openWith(String words) {
    final opened = open();
    setQuery(words);
    return opened;
  }
}

/// The search that Discover's page is. With nothing asked for it shows all of
/// MAL's titles that are not on the list, and it keeps what was asked while
/// another page is up.
@Riverpod(keepAlive: true)
class DiscoverSearch extends _$DiscoverSearch with TitleSearch {
  @override
  ProviderListenable<QuickState> get provider => discoverSearchProvider;

  @override
  QuickState build() => startSearch(
    const QuickState(browses: true, grouped: true, searching: true),
  );

  /// How often words were handed over, so the page's field takes them up.
  var handed = 0;

  /// The page came up. What was found before stands, less what is on the list
  /// since.
  @override
  Future<void> open() async {
    if (state.open) {
      _added.clear();
      if (state.failed) return lookFurther();
      return _refreshAfterEdit();
    }
    state = state.copyWith(open: true, hidden: _hiddenNow());
    await _readList();
    _find(state.query, wait: Duration.zero);
  }

  // a page is left, not closed
  @override
  void close() {}

  /// Asks for [words] alone, as Quick search hands them over, on the tab that
  /// shows them.
  void take(String words) {
    handed++;
    ref.read(discoverTabChoiceProvider.notifier).pick(DiscoverTab.search);
    state = state.copyWith(
      query: words,
      filter: const LibraryFilter(),
      order: SearchOrder.top,
    );
    if (state.open) _find(words, wait: Duration.zero);
  }
}

/// Whether Discover's filters stand beside its results.
@Riverpod(keepAlive: true)
class DiscoverFilterOpen extends _$DiscoverFilterOpen {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void close() => state = false;
}

/// A search's state and actions: open, type, narrow, move focus, open a row.
mixin TitleSearch on AnyNotifier<QuickState, QuickState> {
  /// Where its state is watched, for the parts the searches share.
  ProviderListenable<QuickState> get provider;

  Timer? _debounce;
  Timer? _listWait;

  // a newer search or a close makes an older answer stale
  int _run = 0;

  // the search Enter was pressed in before its rows were there
  int? _enterRun;

  // the titles found online so far, narrowed again whenever the list or the
  // filters change, and MAL's own words for those not saved yet
  List<QuickRow> _pool = const [];
  final _unsaved = <int, Map<String, dynamic>>{};
  int _answeredRun = 0;

  // where the titles come from, the next part of it to ask for, and how far
  // to go on before it is enough
  SearchSource? _source;
  var _part = 0;
  var _wanted = _wantedRows;
  var _stopAt = _lookMost;

  // what the user's own list says for a title: the studios they rate high,
  // and the rest of the franchises they have, read once one of the filters asks
  Set<String> _studios = const {};
  Set<int>? _franchise;

  // a filter that ends after a newer one began read an older list
  int _shown = 0;

  EntrySearch? _search;
  Map<String, LibraryEntry> _entries = {};
  TitleLanguage _language = TitleLanguage.romaji;

  /// What a search builds: it follows the list from here on, and begins as
  /// [start].
  @protected
  QuickState startSearch(QuickState start) {
    // an entry the shown entry map leaves out leaves the rows at once, and
    // comes back with it
    ref.listen(shownEntryProvider, (was, now) {
      _hide();
      // a title removed for good is off the list now, so it can be among
      // the titles found online
      final gone = now.value?.gone;
      if (gone != null && !setEquals(gone, was?.value?.gone)) {
        unawaited(_showOnlineAgain());
      }
    });
    ref.onDispose(() {
      _debounce?.cancel();
      _listWait?.cancel();
      menuAsked.dispose();
    });
    return start;
  }

  /// Reads the list ahead of the first open, so Recent shows at once.
  Future<void> warm() async {
    if (_search != null) return;
    await _readList();
    await _loadRecent();
  }

  /// Reads the list again after every name in it changed, so the next open
  /// does not start with the old ones.
  Future<void> readAgain() async {
    if (_search == null) return;
    await _readList();
    await _loadRecent();
    // what was found has the old ones too
    if (state.asking) _find(state.query, wait: Duration.zero);
  }

  // the recent rows of the last read, so the panel opens with them in place
  // and nothing pops in while it grows
  List<QuickRow> _recent = const [];

  // the picks Recent shows, read as the search opens and held while it is
  // open, so a tick does not move rows under the pointer
  List<SearchPick> _picks = const [];
  Future<void> _saving = Future.value();
  var _picked = false;

  Future<void> open() async {
    if (state.open) return;
    state = QuickState(
      open: true,
      recent: _recent,
      hidden: _hiddenNow(),
      grouped: TouchTarget.active,
    );
    // the first open, before the list was ever read, has to wait for it;
    // after that the list is read again once the panel has settled, not
    // while it grows
    if (_search == null) {
      await _readList();
    } else {
      await Future<void>.delayed(Timings.quickOpenSettle);
      if (!state.open) return;
      await _readList();
    }
    if (!state.open) return;
    await _showRecent();
    if (state.asking) _find(state.query, wait: Timings.searchDebounce);
  }

  Future<void> _loadRecent() async {
    _picks = await _search!.findPicks();
    _recent = await _recentRows();
  }

  Future<void> _showRecent() async {
    await _loadRecent();
    if (state.open) state = state.copyWith(recent: _recent);
  }

  // closes the open status menu, which Escape ends before the search
  VoidCallback? _closeMenu;

  bool get menuOpen => _closeMenu != null;

  /// Pinged when the Menu key is pressed; the highlighted row opens its menu.
  final menuAsked = ValueNotifier(0);

  void askMenu() {
    if (!menuOpen) menuAsked.value++;
  }

  void menuChanged(bool open, VoidCallback close) {
    if (open) {
      _closeMenu = close;
    } else if (_closeMenu == close) {
      _closeMenu = null;
      // what was edited in the panel shows in the rows now
      if (state.open) _refreshAfterEdit();
    }
  }

  /// Escape: the status menu if one is open, else the search.
  void escape() {
    final menu = _closeMenu;
    menu != null ? menu() : close();
  }

  void close() {
    _debounce?.cancel();
    _listWait?.cancel();
    _closeMenu = null;
    _run++;
    _dropOnline();
    _added.clear();
    _franchise = null;
    state = const QuickState();
    if (_picked) {
      _picked = false;
      // ready before the next open
      unawaited(_saving.then((_) => _loadRecent()));
    }
  }

  // [row] was picked: opened, ticked or given a status
  void _remember(QuickRow row) {
    final search = _search;
    if (search == null) return;
    _picked = true;
    final pick = (entryId: row.entryId, malId: row.malId);
    final page = _unsaved.remove(row.malId);
    Future<void> save() async {
      if (page != null) {
        await ref.read(servicesProvider).matching?.searchRequest.savePages([
          page,
        ], fields: browseFields);
      }
      await search.addPick(pick);
    }

    _saving = _saving.then((_) => save()).catchError((
      Object error,
      StackTrace stack,
    ) {
      // the next pick still saves
      logError('search', 'pick not saved', error, stack);
    });
  }

  /// Clear beside Recent: forgets every pick.
  Future<void> clearRecent() async {
    _picks = const [];
    _recent = const [];
    state = state.copyWith(recent: _recent);
    final search = _search;
    if (search == null) return;
    await (_saving = _saving.then((_) => search.removePicks()));
  }

  void toggle() => state.open ? close() : open();

  /// Narrows the rows to [filter], after [wait] where that means asking MAL
  /// something else, as a slider being dragged does at every step.
  void setFilter(LibraryFilter filter, {Duration wait = Duration.zero}) =>
      _narrow(filter, state.order, wait: wait);

  void setOrder(SearchOrder order) => _narrow(state.filter, order);

  void _narrow(
    LibraryFilter filter,
    SearchOrder order, {
    Duration wait = Duration.zero,
  }) {
    if (filter == state.filter && order == state.order) return;
    final was = state;
    state = state.copyWith(filter: filter, order: order);
    if (was.asking &&
        state.asking &&
        !(was.failed && !was.canLookFurther) &&
        _planFor(was) == _planFor(state) &&
        _asksFranchise(was.filter) == _asksFranchise(filter)) {
      // the titles in hand answer it, or the ones on their way will
      _wanted = _wantedRows;
      _stopAt = state.lookedAt + _lookMost;
      if (!state.searching && !state.looking) {
        _debounce?.cancel();
        _debounce = Timer(wait, _goOn);
      }
      return;
    }
    _dropOnline();
    state = state.copyWith(mine: const [], online: const []);
    _find(state.query, wait: wait);
  }

  /// Takes off every filter, and the order with them.
  void clearFilters() => _narrow(const LibraryFilter(), SearchOrder.top);

  static bool _asksFranchise(LibraryFilter filter) =>
      filter.pickedIn(FilterField.forYou).contains(inYourFranchise);

  /// Where the titles [state] asks for come from, or null when the list alone
  /// answers it.
  SearchSource? _planFor(QuickState state) {
    if (ref.read(servicesProvider).matching == null) return null;
    if (state.typing && state.query.runes.length < minQueryLength) return null;
    return planSearch(
      typed: state.typing,
      filter: state.filter,
      order: state.order,
      now: DateTime.now(),
    );
  }

  void setQuery(String text) {
    // a space more asks for nothing new
    if (text.trim() == state.query && !state.failed) return;
    _find(text, wait: Timings.searchDebounce);
  }

  void _find(String text, {required Duration wait}) {
    final query = text.trim();
    _debounce?.cancel();
    _listWait?.cancel();
    final run = ++_run;
    // without words the rows on screen are no part of what comes
    final blank = query.isEmpty && state.typing;
    state = state.copyWith(
      query: query,
      mine: blank ? const [] : null,
      online: blank ? const [] : null,
      looking: false,
      canLookFurther: false,
      lookedAt: 0,
      failed: false,
    );
    if (!state.asking || _planFor(state) == null) {
      _dropOnline();
      state = state.copyWith(
        mine: state.asking ? _mineRows(query) : const [],
        online: const [],
        searching: false,
        // a page of all anime has nothing to show without MAL
        failed:
            state.browses &&
            !isListOnly(state.filter) &&
            ref.read(servicesProvider).matching == null,
        focus: 0,
      );
      return;
    }
    // the list's rows wait for MAL's, and the rows on screen stay still
    // until both are in, so nothing pops in or jumps (owner, 2026-12-10)
    state = state.copyWith(searching: true);
    _debounce = Timer(wait, () => _fetch(query, run));
    _listWait = Timer(
      wait + Timings.searchListWait,
      () => _showListAlone(query, run),
    );
  }

  // MAL is slow: the list's rows show without it, and MAL's follow
  void _showListAlone(String query, int run) {
    if (run != _run || !(state.waiting || state.found.isEmpty)) return;
    state = state.copyWith(mine: _mineRows(query), online: const [], focus: 0);
    _finishEnter();
  }

  void moveFocus(int step) {
    _enterRun = null;
    final count = state.rows.length;
    if (count == 0) return;
    state = state.copyWith(focus: (state.focus + step).clamp(0, count - 1));
  }

  void focusRow(int index) {
    if (index != state.focus) state = state.copyWith(focus: index);
  }

  /// Enter on the highlighted row. Pressed before the rows are the typed
  /// word's, it opens the first of them once they are in.
  void activate() {
    if (state.waiting) {
      _enterRun = _run;
      return;
    }
    final rows = state.rows;
    if (state.focus < rows.length) openRow(rows[state.focus]);
  }

  // what is typed or closed meanwhile begins another run, and lets it go
  void _finishEnter() {
    if (_enterRun != _run || state.waiting) return;
    _enterRun = null;
    activate();
  }

  /// Ctrl+Enter on the highlighted row: the checkbox, from the keys.
  void completeFocused() {
    if (state.waiting) return;
    final rows = state.rows;
    if (state.focus < rows.length) toggleComplete(rows[state.focus]);
  }

  /// Where an opened row goes. The layer sets it, since a provider has no
  /// router.
  void Function(QuickRow row)? onOpenRow;

  void openRow(QuickRow row) {
    _remember(row);
    close();
    onOpenRow?.call(row);
  }

  /// The checkbox: complete a title on the list or take that back, or add a
  /// title that is not on the list as Completed.
  Future<void> toggleComplete(QuickRow row) async {
    _remember(row);
    // the status shown, which the rows may not have read yet
    final shown = _shownRow(row);
    final entryId = shown?.entryId ?? row.entryId;
    final completed = shown == null
        ? row.completed
        : shown.status == EntryStatus.completed;
    if (entryId != null && completed) {
      await ref.read(entryActionsProvider).uncheck(entryId);
      await _refreshAfterEdit();
    } else {
      await _setStatus(row, EntryStatus.completed);
    }
  }

  /// One episode more of a title on the list, from its row.
  Future<void> addEpisode(QuickRow row) async {
    final entryId = _shownRow(row)?.entryId ?? row.entryId;
    if (entryId == null) return;
    _remember(row);
    await ref.read(entryActionsProvider).addEpisode(entryId);
  }

  /// A pick in a row's status menu: sets [status] on a title on the list, or
  /// adds a title found online with it.
  Future<void> setStatus(QuickRow row, EntryStatus status) {
    _remember(row);
    return _setStatus(row, status);
  }

  // sets [status] on a title on the list, or adds a title that is not on it
  // with that status
  Future<void> _setStatus(QuickRow row, EntryStatus status) async {
    final actions = ref.read(entryActionsProvider);
    // a title found online may be on the list since, by its last add
    final entryId = _shownRow(row)?.entryId ?? row.entryId;
    final malId = row.malId;
    if (entryId != null) {
      await actions.setStatus(entryId, status);
    } else if (malId != null) {
      _added[malId] = row;
      // its details first, so the entry has its type and cover from the start
      await _saving;
      await addFoundTitle(ref, row, status);
    }
    await _refreshAfterEdit();
  }

  ShownValues? _shownRow(QuickRow row) =>
      findShownRow(ref.read(shownEntryProvider).value, row);

  Future<void> _fetch(String query, int run) async {
    final matching = ref.read(servicesProvider).matching;
    final source = _planFor(state);
    if (matching == null || source == null || _search == null) {
      if (run == _run) {
        _listWait?.cancel();
        state = state.copyWith(
          mine: _mineRows(query),
          online: const [],
          searching: false,
          focus: 0,
        );
        _finishEnter();
      }
      return;
    }
    // a title added keeps its place among the answers it was found in
    if (source != _source) _added.clear();
    _source = source;
    _part = 0;
    _wanted = _wantedRows;
    _stopAt = _lookMost;
    await _look(run);
  }

  /// Look further, under the last row: goes through more of MAL's list, or
  /// asks again when its first answer never came.
  void lookFurther() {
    if (state.searching || state.looking) return;
    if (state.failed && !state.canLookFurther) {
      _find(state.query, wait: Duration.zero);
      return;
    }
    if (!state.canLookFurther) return;
    _wanted = state.foundOnline + _wantedRows;
    _stopAt = state.lookedAt + _lookMost;
    _goOn();
  }

  // asks for the next parts if the rows are too few for the filters
  void _goOn() {
    if (!state.canLookFurther || state.foundOnline >= _wanted) return;
    state = state.copyWith(looking: true, failed: false);
    unawaited(_look(_run));
  }

  Future<void> _look(int run) async {
    try {
      await _askParts(run);
    } catch (error, stack) {
      logError('search', 'answer not read', error, stack);
      if (ref.mounted && run == _run) _fail();
    }
  }

  // what is in hand stays, and the first part shows the list alone
  void _fail() {
    _listWait?.cancel();
    final first = state.searching;
    if (first) _dropOnline();
    state = state.copyWith(
      mine: first ? _mineRows(state.query) : null,
      online: first ? const [] : null,
      searching: false,
      looking: false,
      failed: true,
      focus: first ? 0 : null,
    );
    _finishEnter();
  }

  // asks part after part until there are enough rows, each shown as it comes
  Future<void> _askParts(int run) async {
    final matching = ref.read(servicesProvider).matching!;
    var asks = 0;
    if (_asksFranchise(state.filter) && _franchise == null) {
      final franchise = await readFranchiseTitles(
        ref.read(servicesProvider).databases,
        {for (final entry in _entries.values) ?entry.malId},
      );
      if (run != _run) return;
      _franchise = franchise;
    }
    while (true) {
      final part = await _askPart(matching, _source!, _part, run);
      if (run != _run) return;
      if (part == null) return _fail();
      _listWait?.cancel();
      final first = state.searching;
      final (:rows, :pages, :asked, :isLast) = part;
      // the last search's titles stand until this one has some
      if (_part == 0) _dropOnline();
      _pool = [..._pool, ...rows];
      for (final page in pages) {
        _unsaved[page['id'] as int] = page;
      }
      ref.read(hiddenTitlesProvider.notifier).addFound([
        for (final page in pages)
          if (adultMarks.contains(page['nsfw'])) page['id'] as int,
      ]);
      _part++;
      _answeredRun = run;
      final online = await _filterOnline(_search!);
      if (run != _run) return;
      // a newer reading of the list has these rows in hand and shows them
      state = state.copyWith(
        // the answer can tell more of a title on the list
        mine: online != null ? _mineRows(state.query) : null,
        online: online,
        searching: online == null ? null : false,
        failed: false,
        focus: first && online != null ? 0 : null,
        lookedAt: state.lookedAt + asked,
        canLookFurther: !isLast,
      );
      final goesOn =
          !isLast &&
          ++asks < _askMost &&
          state.foundOnline < _wanted &&
          state.lookedAt < _stopAt;
      state = state.copyWith(looking: goesOn);
      _finishEnter();
      if (run != _run || !goesOn) return;
    }
  }

  // one part of [source] as rows, with MAL's words for those that are not
  // saved and how many titles it was read from
  Future<
    ({
      List<QuickRow> rows,
      List<Map<String, dynamic>> pages,
      int asked,
      bool isLast,
    })?
  >
  _askPart(Matching matching, SearchSource source, int part, int run) async {
    final request = matching.searchRequest;
    bool wanted() => run == _run;
    String? under;
    int? asked;
    final List<Map<String, dynamic>>? pages;
    final bool isLast;
    switch (source) {
      case WordSource():
        final found = await matching.searchPages(
          state.query,
          correct: _search!.correctedQuery,
          limit: state.grouped ? searchPageSize : quickFetch,
        );
        pages = found?.results;
        isLast = true;
      case RankedSource(:final ranking):
        pages = await request.listRanked(
          ranking,
          offset: part * listPageSize,
          wanted: wanted,
        );
        isLast = pages != null && pages.length < listPageSize;
      case SeasonSource(:final seasons):
        // filters can leave no season at all, as a year still to come does
        if (seasons.isEmpty) {
          return (
            rows: const <QuickRow>[],
            pages: const <Map<String, dynamic>>[],
            asked: 0,
            isLast: true,
          );
        }
        final season = seasons[part];
        final name = getSeasonName(season);
        under = formatAnimeSeason(season);
        final all = await request.listSeason(season.year, name, wanted: wanted);
        asked = all?.length;
        pages = all == null ? null : filterBegan(all, season);
        isLast = part + 1 >= seasons.length;
      case FranchiseSource():
        final saved = await readSavedPages(
          ref.read(servicesProvider).databases,
          _franchise ?? const {},
        );
        pages = saved.values.toList();
        // the list's franchises, not a part of something larger
        asked = 0;
        isLast = true;
    }
    if (pages == null || run != _run) return null;
    return (
      rows: [
        for (final page in pages)
          buildQuickRowFromPage(
            page,
            _language,
            batch: part,
            under: under,
            findReasons: _findReasons,
          ),
      ],
      pages: source is RankedSource || source is SeasonSource
          ? pages
          : const <Map<String, dynamic>>[],
      asked: asked ?? pages.length,
      isLast: isLast,
    );
  }

  List<String> _findReasons(int malId, List<String> studios) => [
    if (_franchise?.contains(malId) ?? false) inYourFranchise,
    if (studios.any(_studios.contains)) byLikedStudio,
  ];

  void _dropOnline() {
    _pool = const [];
    _unsaved.clear();
    _part = 0;
    _shown++;
  }

  // null when a newer filter began while this one waited
  Future<List<QuickRow>?> _filterOnline(EntrySearch search) async {
    final shown = ++_shown;
    final pool = _pool;
    final unlisted = (await search.dropListed([
      for (final row in pool) row.malId!,
    ])).toSet();
    if (shown != _shown) return null;
    // MAL may repeat a page; two rows with one key break the list
    final seen = <int>{};
    return [
      for (final row in pool)
        if (unlisted.contains(row.malId) && seen.add(row.malId!)) row,
    ];
  }

  /// The studios of the titles on the list, for the filters to offer.
  Set<String> listStudios() => {
    for (final entry in _entries.values) ...entry.studios,
  };

  Future<void> _readList() async {
    final databases = ref.read(servicesProvider).databases;
    _language = await readTitleLanguage(databases.record);
    final entries = await loadLibraryEntries(databases, _language);
    _entries = {for (final entry in entries) entry.entryId: entry};
    _studios = findLikedStudios(entries);
    _search = await readEntrySearch(ref);
    _hide();
  }

  // a pick shows as its entry when it is on the list, else from the details
  // the search saved for it
  Future<List<QuickRow>> _recentRows() async {
    if (_picks.isEmpty) return [];
    final byMal = {for (final entry in _entries.values) ?entry.malId: entry};
    final saved = await readSavedPages(ref.read(servicesProvider).databases, [
      for (final pick in _picks) ?pick.malId,
    ]);
    QuickRow? rowFor(SearchPick pick) {
      final entry = _entries[pick.entryId] ?? byMal[pick.malId];
      if (entry != null) return _rowOf(entry);
      final page = saved[pick.malId];
      return page == null ? null : buildQuickRowFromPage(page, _language);
    }

    return [for (final pick in _picks) ?rowFor(pick)];
  }

  // the entries the words match, or without words all of them, for the filters
  List<QuickRow> _mineRows(String query) {
    final found = {for (final row in _pool) row.malId: ?row.page};
    QuickRow build(LibraryEntry entry) => _rowOf(
      entry.withFound(
        found[entry.malId],
        forYou: _findReasons(0, entry.studios),
      ),
    );
    if (query.isEmpty) {
      // a page of all anime leaves the list's own out until they are asked
      // for, but not a title added from it, which stays where it was
      final own =
          !state.browses ||
          state.filter.pickedIn(FilterField.list).contains(onYourList);
      return [
        for (final entry in _entries.values)
          if (own || _added.containsKey(entry.malId)) build(entry),
      ];
    }
    return [
      for (final id in _search?.findEntries(query) ?? const <String>[])
        if (_entries[id] case final entry?) build(entry),
    ];
  }

  // the titles added from the online rows while the search is open: their row
  // stays where it was and keeps its key, so the panel open on it stays open
  final _added = <int, QuickRow>{};

  QuickRow _rowOf(LibraryEntry entry) {
    final row = buildQuickRowFromEntry(entry);
    final found = _added[entry.malId];
    return found == null ? row : row.inPlaceOf(found);
  }

  // the entries the rows may hold that are off the list; none before the
  // map is read
  Set<String> _hiddenNow() =>
      ref.read(shownEntryProvider).value?.removed ?? const {};

  void _hide() {
    if (!state.open) return;
    final hidden = _hiddenNow();
    if (!setEquals(hidden, state.hidden)) {
      state = state.copyWith(hidden: hidden);
    }
  }

  Future<void> _showOnlineAgain() async {
    final search = _search;
    // only once the words typed have their answer: one still coming filters
    // its own rows
    bool answered() =>
        state.open && state.asking && !state.searching && _answeredRun == _run;
    if (search == null || !answered()) return;
    final online = await _filterOnline(search);
    if (online == null || !answered()) return;
    state = state.copyWith(online: online);
  }

  Future<void> _refreshAfterEdit() async {
    await _readList();
    if (!state.open) return;
    _recent = await _recentRows();
    final online = await _filterOnline(_search!);
    if (!state.open) return;
    // rows still waiting for a new word's answer from MAL stay as they are;
    // the answer brings the list's and MAL's together. An answer already in,
    // whose own filter lost its turn to this one, shows from here
    final held = state.waiting && _answeredRun != _run;
    state = state.copyWith(
      recent: _recent,
      mine: state.asking && !held ? _mineRows(state.query) : null,
      online: held ? null : online,
      // the answer shown may be one whose own filter lost its turn
      searching: online != null && _answeredRun == _run ? false : null,
    );
    _finishEnter();
  }
}
