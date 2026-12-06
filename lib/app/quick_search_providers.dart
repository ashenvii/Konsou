import 'dart:async';
import 'dart:math';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/timings.dart';
import '../library/earlier_titles.dart';
import '../library/entry_status.dart';
import '../library/library_row.dart';
import '../library/load_library.dart';
import '../library/quick_search.dart';
import '../library/title_language.dart';
import '../mal/search_request.dart';
import '../search/entry_search.dart';
import 'library_providers.dart';
import 'providers.dart';

part 'quick_search_providers.g.dart';

/// Quick search's state and actions: open, type, page, move focus, open a row.
@Riverpod(keepAlive: true)
class QuickSearch extends _$QuickSearch {
  Timer? _debounce;

  // a newer search or a close makes an older answer stale
  int _run = 0;

  // online results already fetched, and the words they were fetched for
  int _offset = 0;
  String _searched = '';

  EntrySearch? _search;
  Map<String, LibraryEntry> _entries = {};
  TitleLanguage _language = TitleLanguage.romaji;

  @override
  QuickState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const QuickState();
  }

  /// Reads the list ahead of the first open, so Recent shows at once.
  Future<void> warm() async {
    if (_search == null) await _readList();
  }

  Future<void> open() async {
    if (state.open) return;
    state = const QuickState(open: true);
    // the last read shows now; the list is read again under it
    if (_search != null) state = state.copyWith(recent: await _recentRows());
    if (!state.open) return;
    await _readList();
    if (!state.open) return;
    state = state.copyWith(recent: await _recentRows());
    if (state.typing) setQuery(state.query);
  }

  void close() {
    _debounce?.cancel();
    _run++;
    state = const QuickState();
  }

  void toggle() => state.open ? close() : open();

  void setQuery(String text) {
    final query = text.trim();
    _debounce?.cancel();
    final run = ++_run;
    _offset = 0;
    if (query.isEmpty) {
      state = state.copyWith(
        query: '',
        mine: const [],
        online: const [],
        searching: false,
        onlineMore: false,
        failed: false,
        shown: quickFirst,
        focus: 0,
      );
      return;
    }
    final online =
        query.runes.length >= minQueryLength &&
        ref.read(servicesProvider).matching != null;
    state = state.copyWith(
      query: query,
      mine: _mineRows(query),
      // the last online rows stay until the new ones arrive, so the screen
      // does not blink empty between two words
      online: online ? null : const [],
      searching: online,
      paging: false,
      onlineMore: false,
      failed: false,
      shown: quickFirst,
      focus: 0,
    );
    if (online) {
      _debounce = Timer(Timings.searchDebounce, () => _fetch(query, run));
    }
  }

  /// Shows more rows, and asks online for more when what it has runs out.
  /// The highlight moves to the first row that was not there.
  Future<void> loadMore() async {
    final before = state;
    // a second Enter while the first page is still coming asks for nothing
    if (!before.hasMore) return;
    final run = _run;
    state = before.copyWith(
      shown: before.shown + quickPage,
      focus: before.rows.length,
    );
    if (before.onlineMore && state.ranked.length < state.shown) {
      state = state.copyWith(searching: true, paging: true);
      await _fetch(before.query, run);
    }
    if (run != _run) return;
    final last = state.rows.length - 1;
    if (state.focus > last) state = state.copyWith(focus: max(0, last));
  }

  void moveFocus(int step) {
    final count = state.itemCount;
    if (count == 0) return;
    state = state.copyWith(focus: (state.focus + step).clamp(0, count - 1));
  }

  void focusRow(int index) {
    if (index != state.focus) state = state.copyWith(focus: index);
  }

  /// Enter on the highlighted row, or a click on Show more.
  void activate() {
    final rows = state.rows;
    if (state.hasMore && state.focus == rows.length) {
      loadMore();
      return;
    }
    if (state.focus < rows.length) openRow(rows[state.focus]);
  }

  /// Ctrl+Enter on the highlighted row: the checkbox, from the keys.
  void completeFocused() {
    final rows = state.rows;
    if (state.focus < rows.length) toggleComplete(rows[state.focus]);
  }

  /// Where an opened row goes. The layer sets it, since a provider has no
  /// router.
  void Function(QuickRow row)? onOpenRow;

  void openRow(QuickRow row) {
    close();
    onOpenRow?.call(row);
  }

  /// The checkbox: complete a title on the list or take that back, or add a
  /// title that is not on the list as Completed.
  Future<void> toggleComplete(QuickRow row) async {
    final actions = ref.read(entryActionsProvider);
    final entryId = row.entryId;
    final malId = row.malId;
    if (entryId != null) {
      row.completed
          ? await actions.uncheck(entryId)
          : await actions.setStatus(entryId, EntryStatus.completed);
    } else if (malId != null) {
      await actions.add(
        EarlierTitle(
          malId: malId,
          name: row.name,
          isExtra: false,
          episodes: row.episodes,
        ),
        EntryStatus.completed,
        airing: row.airing,
      );
    }
    await _refreshAfterEdit();
  }

  Future<void> _fetch(String query, int run) async {
    final matching = ref.read(servicesProvider).matching;
    final search = _search;
    if (matching == null || search == null) {
      if (run == _run) state = state.copyWith(searching: false, paging: false);
      return;
    }
    final List<Map<String, dynamic>>? pages;
    var used = _searched;
    if (_offset == 0) {
      final found = await matching.searchPages(
        query,
        correct: search.correctedQuery,
        limit: quickPage,
      );
      pages = found?.results;
      used = found?.shownQuery ?? query;
    } else {
      pages = await matching.searchRequest.search(
        _searched,
        lane: Lane.page,
        limit: quickPage,
        offset: _offset,
      );
    }
    if (run != _run) return;
    if (pages == null) {
      state = state.copyWith(
        online: _offset == 0 ? const [] : null,
        searching: false,
        paging: false,
        failed: true,
      );
      return;
    }
    final unlisted = (await search.dropListed([
      for (final page in pages) page['id'] as int,
    ])).toSet();
    if (run != _run) return;
    _searched = used;
    _offset += pages.length;
    state = state.copyWith(
      online: [
        // the first page replaces the rows of the old word
        if (_offset > pages.length) ...state.online,
        for (final page in pages)
          if (unlisted.contains(page['id'] as int))
            quickRowFromPage(page, _language),
      ],
      onlineMore: pages.length >= quickPage,
      searching: false,
      paging: false,
      failed: false,
    );
  }

  Future<void> _readList() async {
    final databases = ref.read(servicesProvider).databases;
    _language = await readTitleLanguage(databases.record);
    final entries = await loadLibraryEntries(databases, _language);
    _entries = {for (final entry in entries) entry.entryId: entry};
    _search = await readEntrySearch(ref);
  }

  Future<List<QuickRow>> _recentRows() async => [
    for (final id in await _search!.findRecent())
      if (_entries[id] case final entry?) quickRowFromEntry(entry),
  ];

  List<QuickRow> _mineRows(String query) => [
    for (final id in _search?.findEntries(query) ?? const <String>[])
      if (_entries[id] case final entry?) quickRowFromEntry(entry),
  ];

  /// After an edit: the rows read again, and a title just added moves from the
  /// online group to the list.
  Future<void> _refreshAfterEdit() async {
    await _readList();
    if (!state.open) return;
    final stillOnline = (await _search!.dropListed([
      for (final row in state.online) ?row.malId,
    ])).toSet();
    state = state.copyWith(
      recent: await _recentRows(),
      mine: state.typing ? _mineRows(state.query) : null,
      online: [
        for (final row in state.online)
          if (stillOnline.contains(row.malId)) row,
      ],
    );
  }
}
