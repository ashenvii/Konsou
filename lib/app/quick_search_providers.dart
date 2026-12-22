import 'dart:async';
import 'dart:convert';
import 'dart:ui' show VoidCallback;

import 'package:flutter/foundation.dart' show ValueNotifier, setEquals;

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/timings.dart';
import '../library/earlier_titles.dart';
import '../library/entry_status.dart';
import '../library/library_row.dart';
import '../library/load_library.dart';
import '../library/quick_search.dart';
import '../library/title_language.dart';
import '../mal/search_request.dart';
import '../net/log.dart';
import '../search/entry_search.dart';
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

/// Quick search's state and actions: open, type, move focus, open a row.
@Riverpod(keepAlive: true)
class QuickSearch extends _$QuickSearch {
  Timer? _debounce;
  Timer? _listWait;

  // a newer search or a close makes an older answer stale
  int _run = 0;

  // the last answer, filtered again whenever the list changes
  List<Map<String, dynamic>> _pages = const [];
  int _answeredRun = 0;

  // a filter that ends after a newer one began read an older list
  int _shown = 0;

  EntrySearch? _search;
  Map<String, LibraryEntry> _entries = {};
  TitleLanguage _language = TitleLanguage.romaji;

  @override
  QuickState build() {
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
    return const QuickState();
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
    state = QuickState(open: true, recent: _recent, hidden: _hiddenNow());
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
    if (state.typing) setQuery(state.query);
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
    _saving = _saving.then((_) => search.addPick(pick)).catchError((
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

  void setQuery(String text) {
    final query = text.trim();
    _debounce?.cancel();
    _listWait?.cancel();
    final run = ++_run;
    if (query.isEmpty) {
      _dropOnline();
      state = state.copyWith(
        query: '',
        mine: const [],
        online: const [],
        searching: false,
        failed: false,
        focus: 0,
      );
      return;
    }
    final online =
        query.runes.length >= minQueryLength &&
        ref.read(servicesProvider).matching != null;
    if (!online) {
      _dropOnline();
      state = state.copyWith(
        query: query,
        mine: _mineRows(query),
        online: const [],
        searching: false,
        failed: false,
        focus: 0,
      );
      return;
    }
    // the list's rows wait for MAL's, and the rows on screen stay still
    // until both are in, so nothing pops in or jumps (owner, 2026-12-10)
    state = state.copyWith(query: query, searching: true, failed: false);
    _debounce = Timer(Timings.searchDebounce, () => _fetch(query, run));
    _listWait = Timer(
      Timings.searchDebounce + Timings.searchListWait,
      () => _showListAlone(query, run),
    );
  }

  // MAL is slow: the list's rows show without it, and MAL's follow
  void _showListAlone(String query, int run) {
    if (run != _run || !state.waiting) return;
    state = state.copyWith(mine: _mineRows(query), online: const [], focus: 0);
  }

  void moveFocus(int step) {
    final count = state.rows.length;
    if (count == 0) return;
    state = state.copyWith(focus: (state.focus + step).clamp(0, count - 1));
  }

  void focusRow(int index) {
    if (index != state.focus) state = state.copyWith(focus: index);
  }

  /// Enter on the highlighted row, once the rows are the typed word's.
  void activate() {
    if (state.waiting) return;
    final rows = state.rows;
    if (state.focus < rows.length) openRow(rows[state.focus]);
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
      _added[malId] = row.key;
      await actions.add(
        EarlierTitle(
          malId: malId,
          name: row.name,
          isExtra: false,
          episodes: row.episodes,
        ),
        status,
        airing: row.airing,
      );
    }
    await _refreshAfterEdit();
  }

  ShownValues? _shownRow(QuickRow row) =>
      findShownRow(ref.read(shownEntryProvider).value, row);

  Future<void> _fetch(String query, int run) async {
    final matching = ref.read(servicesProvider).matching;
    final search = _search;
    if (matching == null || search == null) {
      if (run == _run) {
        _listWait?.cancel();
        state = state.copyWith(
          mine: _mineRows(query),
          online: const [],
          searching: false,
          focus: 0,
        );
      }
      return;
    }
    final found = await matching.searchPages(
      query,
      correct: search.correctedQuery,
      limit: quickFetch,
    );
    if (run != _run) return;
    _listWait?.cancel();
    final pages = found?.results;
    if (pages == null) {
      _dropOnline();
      state = state.copyWith(
        mine: _mineRows(query),
        online: const [],
        searching: false,
        failed: true,
        focus: 0,
      );
      return;
    }
    _pages = pages;
    _answeredRun = run;
    final online = await _filterOnline(search);
    if (online == null || run != _run) return;
    state = state.copyWith(
      mine: _mineRows(query),
      online: online,
      searching: false,
      failed: false,
      focus: 0,
    );
  }

  void _dropOnline() {
    _pages = const [];
    _shown++;
  }

  // null when a newer filter began while this one waited
  Future<List<QuickRow>?> _filterOnline(EntrySearch search) async {
    final shown = ++_shown;
    final pages = _pages;
    final unlisted = (await search.dropListed([
      for (final page in pages) page['id'] as int,
    ])).toSet();
    if (shown != _shown) return null;
    // MAL may repeat a page; two rows with one key break the list
    final seen = <int>{};
    return [
      for (final page in pages)
        if (unlisted.contains(page['id'] as int) && seen.add(page['id'] as int))
          buildQuickRowFromPage(page, _language),
    ];
  }

  Future<void> _readList() async {
    final databases = ref.read(servicesProvider).databases;
    _language = await readTitleLanguage(databases.record);
    final entries = await loadLibraryEntries(databases, _language);
    _entries = {for (final entry in entries) entry.entryId: entry};
    _search = await readEntrySearch(ref);
    _hide();
  }

  // a pick shows as its entry when it is on the list, else from the details
  // the search saved for it
  Future<List<QuickRow>> _recentRows() async {
    if (_picks.isEmpty) return [];
    final byMal = {for (final entry in _entries.values) ?entry.malId: entry};
    final details = ref.read(servicesProvider).databases.details;
    final saved = {
      for (final row
          in await (details.select(details.detail)..where(
                (row) =>
                    row.provider.equals('mal') &
                    row.providerId.isIn([
                      for (final pick in _picks) ?pick.malId,
                    ]),
              ))
              .get())
        row.providerId: row.json,
    };
    QuickRow? rowFor(SearchPick pick) {
      final entry = _entries[pick.entryId] ?? byMal[pick.malId];
      if (entry != null) return _rowOf(entry);
      final json = saved[pick.malId];
      if (json == null) return null;
      return buildQuickRowFromPage({
        ...jsonDecode(json) as Map<String, dynamic>,
        'id': pick.malId,
      }, _language);
    }

    return [for (final pick in _picks) ?rowFor(pick)];
  }

  List<QuickRow> _mineRows(String query) => [
    for (final id in _search?.findEntries(query) ?? const <String>[])
      if (_entries[id] case final entry?) _rowOf(entry),
  ];

  // the MAL pages added from the online rows while the search is open: their
  // row keeps its key, so the panel open on it stays open
  final _added = <int, String>{};

  QuickRow _rowOf(LibraryEntry entry) {
    final row = buildQuickRowFromEntry(entry);
    final kept = _added[entry.malId];
    return kept == null ? row : row.withKey(kept);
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
        state.open && state.typing && !state.searching && _answeredRun == _run;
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
      mine: state.typing && !held ? _mineRows(state.query) : null,
      online: held ? null : online,
      // the answer shown may be one whose own filter lost its turn
      searching: online != null && _answeredRun == _run ? false : null,
    );
  }
}
