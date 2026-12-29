import 'dart:async';

import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../components/countdown.dart';
import '../components/touch_target.dart';
import '../data/record_database.dart' show Entry;
import '../design/timings.dart';
import '../library/entry_edits.dart';
import '../library/entry_status.dart';
import '../library/filter_presets.dart';
import '../library/library_display.dart';
import '../library/library_filter.dart';
import '../library/library_row.dart';
import '../library/library_view.dart';
import '../library/load_library.dart';
import '../search/entry_search.dart';
import 'shown_entries.dart';
import 'detail_providers.dart';
import 'entry_actions.dart';
import 'providers.dart';
import 'saved_choice.dart';
import 'toast_host.dart';

part 'library_providers.g.dart';

/// The Library's rows, reloaded at most once per gap after data changes.
@riverpod
Future<List<LibraryRow>> libraryRows(Ref ref) async {
  final services = ref.watch(servicesProvider);
  // one reload per gap, not one per save
  final slow = Countdown(onDone: ref.invalidateSelf);
  final quick = Countdown(onDone: ref.invalidateSelf);
  final listener = services.dataChanged.listen((_) {
    if (!slow.running) slow.start(Timings.reloadGap);
  });
  final screenListener = services.screenDataChanged.listen((_) {
    if (!quick.running) quick.start(Timings.screenReloadGap);
  });
  ref.onDispose(() {
    slow.dispose();
    quick.dispose();
    listener.cancel();
    screenListener.cancel();
  });
  final databases = services.databases;
  return loadLibraryRowsAside(
    databases,
    await readTitleLanguage(databases.record),
  );
}

/// The shared [EntryEdits], telling sync about each change.
@Riverpod(keepAlive: true)
EntryEdits entryEdits(Ref ref) {
  final services = ref.watch(servicesProvider);
  return EntryEdits(
    databases: services.databases,
    onChanged: () => services.sync?.noteChange(),
  );
}

/// The shared [EntryActions], wired to the toast host.
@Riverpod(keepAlive: true)
EntryActions entryActions(Ref ref) {
  final host = ref.watch(toastHostProvider.notifier);
  return EntryActions(
    databases: ref.watch(servicesProvider).databases,
    edits: ref.watch(entryEditsProvider),
    show: host.show,
    answerReview: host.answerReview,
    onEdited: () => ref
      ..invalidate(libraryRowsProvider)
      // Undo may have given its entry another id
      ..invalidate(notLinkedPageProvider),
    pending: _ShownEdits(ref),
    onStep: () {
      if (TouchTarget.active) unawaited(HapticFeedback.selectionClick());
    },
    hide: (entryIds, {required hidden}) {
      final removing = ref.read(libraryRemovingProvider.notifier);
      hidden ? removing.hide(entryIds) : removing.show(entryIds);
    },
    keepRows: (entryIds) => _keepShown(ref, entryIds),
    light: (entryIds, {required returned}) {
      // a held order has no place for a title that comes back
      if (returned) ref.invalidate(libraryKeptProvider);
      ref.read(libraryLitProvider.notifier).light(entryIds);
    },
  );
}

// a row in view stays where it is when Undo moves its title to another tab;
// one that is not in view is not brought into a tab it does not belong to, or
// past a filter
void _keepShown(Ref ref, List<String> entryIds) {
  final rows = ref.read(libraryShownRowsProvider);
  if (rows == null) return;
  final kept = ref.read(libraryKeptProvider);
  final inView = filterRowsByTab(
    filterRows(rows, ref.read(libraryFilterChoiceProvider), keep: kept),
    ref.read(libraryTabChoiceProvider),
    keep: kept,
  );
  final changed = entryIds.toSet();
  for (final row in inView) {
    if (row.holdsAny(changed)) {
      ref.read(libraryKeptProvider.notifier).keep(row.entryId);
    }
  }
}

/// The entries whose rows are lit, just after Undo or Redo changed them; the
/// count makes a repeat fire. Null once their time is up.
@Riverpod(keepAlive: true)
class LibraryLit extends _$LibraryLit {
  Timer? _timer;

  @override
  ({Set<String> entryIds, int count})? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void light(List<String> entryIds) {
    _timer?.cancel();
    _timer = Timer(Timings.rowLitHold, () => state = null);
    state = (entryIds: entryIds.toSet(), count: (state?.count ?? 0) + 1);
  }
}

/// The entries another device added or changed that have not been on screen
/// since. Their row lights as it is first seen, and nothing scrolls to it.
@Riverpod(keepAlive: true)
class UnseenNews extends _$UnseenNews {
  /// More than this at once is a whole list coming in, not news.
  static const most = 30;

  @override
  Set<String> build() {
    ref.listen(syncedNewsProvider, (_, news) {
      if (news.value case final ids? when ids.length <= most) {
        state = {...state, ...ids};
      }
    });
    return {};
  }

  void see(Iterable<String> entryIds) {
    if (entryIds.any(state.contains)) {
      state = state.difference(entryIds.toSet());
    }
  }
}

// edits shown on the shown entry map before they are saved
class _ShownEdits implements PendingEdits {
  _ShownEdits(this._ref);

  final Ref _ref;

  ShownEntry get _shown => _ref.read(shownEntryProvider.notifier);

  @override
  int show(String entryId, EntryStatus status, int episodes) =>
      _shown.press(entryId, status, episodes);

  @override
  int showScore(String entryId, int? score) =>
      _shown.pressScore(entryId, score);

  @override
  void drop(String entryId, int serial) => _shown.drop(entryId, serial);

  @override
  void settle(Entry saved, {int? serial, int? malId}) =>
      _shown.write(saved, serial: serial, malId: malId);

  @override
  void settleRemoved(List<String> entryIds) => _shown.forget(entryIds);
}

/// Entries removed from the Library whose toast is still up: hidden at once,
/// and gone from the rows once the removal is finished.
@Riverpod(keepAlive: true)
class LibraryRemoving extends _$LibraryRemoving {
  @override
  Set<String> build() {
    // a removal is finished once the reloaded rows no longer hold it, seen
    // here so it is let go even while the Library is not on screen
    ref.listen(libraryRowsProvider, (_, rows) {
      if (rows.value case final rows?) settle(rows);
    });
    return {};
  }

  void hide(List<String> entryIds) => state = {...state, ...entryIds};

  void show(List<String> entryIds) =>
      state = state.difference(entryIds.toSet());

  /// Lets go of ids no longer in [rows]: their removal is finished.
  void settle(List<LibraryRow> rows) {
    if (state.isEmpty) return;
    final present = {for (final row in rows) ...row.entryIds};
    final kept = state.intersection(present);
    if (kept.length != state.length) state = kept;
  }
}

/// The rows the Library shows: the saved ones as the shown entry map has
/// them, worked out again only when either changes. A reload that found
/// nothing new is not a change. Until the map is first read, the saved rows.
@riverpod
List<LibraryRow>? libraryShownRows(Ref ref) {
  final saved = ref
      .watch(libraryRowsProvider.select((rows) => RowsSnapshot(rows.value)))
      .rows;
  if (saved == null) return null;
  final shown = ref.watch(shownEntryProvider).value;
  return shown == null ? saved : _asShown(saved, shown);
}

/// [rows] with each row's entry as [shown] has it, less the rows whose entry
/// was removed, whether its removal waits on its toast or went through. A
/// franchise with only another season removed stays.
/// [rows] itself when that changes none of them, so the screen has nothing
/// to work out again.
List<LibraryRow> _asShown(List<LibraryRow> rows, ShownEntries shown) {
  final removed = shown.removed;
  var changed = false;
  final out = <LibraryRow>[];
  for (final row in rows) {
    if (removed.contains(row.entryId)) {
      changed = true;
      continue;
    }
    final entry = shown.findEntry(
      row.entryId,
      own: (
        entryId: row.entryId,
        status: row.status,
        episodes: row.episodesWatched,
        score: row.score,
      ),
    );
    if (entry != null &&
        (entry.status != row.status ||
            entry.episodes != row.episodesWatched ||
            entry.score != row.score)) {
      changed = true;
      out.add(row.withProgress(entry.status, entry.episodes, entry.score));
    } else {
      out.add(row);
    }
  }
  return changed ? out : rows;
}

const _tabKey = 'library.tab';

/// The status the Library was last on.
Future<LibraryTab> readLibraryTab() =>
    readChoice(_tabKey, LibraryTab.values, LibraryTab.all);

/// What [readLibraryTab] gave `main` before anything is drawn, so the Library
/// does not open on All first.
@Riverpod(keepAlive: true)
LibraryTab savedLibraryTab(Ref ref) => LibraryTab.all;

/// The status tab the Library shows, saved between runs.
@Riverpod(keepAlive: true)
class LibraryTabChoice extends _$LibraryTabChoice {
  @override
  LibraryTab build() => ref.watch(savedLibraryTabProvider);

  void select(LibraryTab tab) {
    state = tab;
    unawaited(saveChoice(_tabKey, tab));
    // rows an edit left in view only stay until the tab changes
    ref.invalidate(libraryKeptProvider);
  }
}

/// Rows an edit moved out of the tab, kept in view until the tab changes.
@riverpod
class LibraryKept extends _$LibraryKept {
  @override
  Set<String> build() => {};

  void keep(String entryId) => state = {...state, entryId};
}

/// The Find field's text, or null while Find is closed.
@riverpod
class LibraryFindChoice extends _$LibraryFindChoice {
  @override
  String? build() => null;

  void open() => state ??= '';

  void change(String text) => state = text;

  void close() => state = null;
}

/// The title index over the user's entries, rebuilt when the rows change.
@riverpod
Future<EntrySearch> entrySearch(Ref ref) async {
  ref.watch(libraryRowsProvider);
  final search = EntrySearch(ref.watch(servicesProvider).databases);
  await search.refresh();
  return search;
}

/// The search index for a one-off read. Nothing may be watching it, so it is
/// held while it builds; otherwise it would be disposed before it is done.
Future<EntrySearch> readEntrySearch(Ref ref) async {
  final subscription = ref.listen(entrySearchProvider.future, (_, _) {});
  try {
    return await subscription.read();
  } finally {
    subscription.close();
  }
}

/// The entry ids Find matches, or null when Find is empty.
@riverpod
Future<Set<String>?> libraryFindMatches(Ref ref) async {
  final query = ref.watch(libraryFindChoiceProvider)?.trim() ?? '';
  if (query.isEmpty) return null;
  final search = await ref.watch(entrySearchProvider.future);
  return search.matchingEntries(query);
}

/// The entry the pointer is over, for the keys that act on a row.
@Riverpod(keepAlive: true)
class LibraryHoveredRow extends _$LibraryHoveredRow {
  @override
  String? build() => null;

  /// Puts the title of that row on the list, when it is not on it.
  ValueChanged<EntryStatus>? onAdd;

  void set(String entryId, {ValueChanged<EntryStatus>? onAdd}) {
    state = entryId;
    this.onAdd = onAdd;
  }

  void clear(String entryId) {
    // a row that is gone clears after its frame, when the app may be too
    if (ref.mounted && state == entryId) state = null;
  }
}

/// The letter the A to Z strip last jumped to; the count makes a repeat fire.
@Riverpod(keepAlive: true)
class LibraryLetterJump extends _$LibraryLetterJump {
  @override
  ({String letter, int count})? build() => null;

  void to(String letter) =>
      state = (letter: letter, count: (state?.count ?? 0) + 1);
}

/// A request to open the Display panel, as Shift V makes; the count makes a
/// repeat fire.
@Riverpod(keepAlive: true)
class LibraryDisplayRequest extends _$LibraryDisplayRequest {
  @override
  int build() => 0;

  void open() => state++;
}

/// The filters set on the Library. Like Find, they last while the app runs
/// and are not saved.
@Riverpod(keepAlive: true)
class LibraryFilterChoice extends _$LibraryFilterChoice {
  @override
  LibraryFilter build() => const LibraryFilter();

  void toggle(FilterField field, String value) =>
      state = state.toggle(field, value);

  void setRange(FilterField field, FilterRange range) =>
      state = state.withRange(field, range);

  void clear(FilterField field) => state = state.clear(field);

  void clearAll() => state = const LibraryFilter();

  /// A preset's filters, in place of the ones on.
  void apply(LibraryFilter filter) => state = filter;
}

const _presetsKey = 'library.presets';

/// The Library's saved filter presets, kept between runs, in the order they
/// were saved.
@Riverpod(keepAlive: true)
class LibraryPresets extends _$LibraryPresets {
  @override
  Future<List<FilterPreset>> build() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(
        _presetsKey,
      );
      return saved == null ? const [] : decodePresets(saved);
    } on Exception {
      return const [];
    }
  }

  /// [filter] saved as a new preset under [name].
  Future<void> add(String name, LibraryFilter filter) async => _save([
    ...await _now(),
    FilterPreset(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      filter: filter,
    ),
  ]);

  Future<void> rename(String id, String name) async => _save([
    for (final preset in await _now())
      preset.id == id ? preset.withName(name) : preset,
  ]);

  Future<void> remove(String id) async => _save([
    for (final preset in await _now())
      if (preset.id != id) preset,
  ]);

  // the presets as they are once the saved ones have loaded, so a change
  // made while they load does not write over them. Read after the wait, so
  // changes made together each see the one before
  Future<List<FilterPreset>> _now() async {
    await future;
    return state.requireValue;
  }

  Future<void> _save(List<FilterPreset> presets) async {
    state = AsyncData(presets);
    try {
      await (await SharedPreferences.getInstance()).setString(
        _presetsKey,
        encodePresets(presets),
      );
    } on Exception {
      // not remembered, but they still apply
    }
  }
}

/// Whether the Filter key's panel is open. Shift F and Escape ask through it,
/// and Display closes it; the key tells it when the panel opens or closes.
/// Filters still apply while it is shut; the Filter key counts them.
@Riverpod(keepAlive: true)
class LibraryFilterOpen extends _$LibraryFilterOpen {
  @override
  bool build() => false;

  void toggle() => state ? close() : show();

  void show() => state = true;

  /// Opens at [field], or goes to it when open already.
  void showField(FilterField field) {
    ref.read(libraryFilterJumpProvider.notifier).to(field);
    show();
  }

  void close() {
    ref.read(libraryFilterJumpProvider.notifier).clear();
    state = false;
  }
}

/// The filter the panel was last asked to show; the count makes a repeat
/// fire. Null once the panel shuts, so it opens at its top again.
@Riverpod(keepAlive: true)
class LibraryFilterJump extends _$LibraryFilterJump {
  @override
  ({FilterField field, int count})? build() => null;

  void to(FilterField field) =>
      state = (field: field, count: (state?.count ?? 0) + 1);

  void clear() => state = null;
}

const _sortKey = 'library.sort';
const _sortDescendingKey = 'library.sortDescending';

// All keeps the names from when there was one sort for every status
String _keyFor(LibraryTab tab, String key) =>
    tab == LibraryTab.all ? key : '$key.${tab.name}';

LibrarySort? _readSort(SharedPreferences saved, LibraryTab tab) {
  final name = saved.getString(_keyFor(tab, _sortKey));
  // the sort menu saved A to Z as title
  final by = name == 'title' ? SortBy.name : SortBy.values.asNameMap()[name];
  if (by == null) return null;
  final descending = saved.getBool(_keyFor(tab, _sortDescendingKey));
  return descending == null
      ? getFirstOrder(by)
      : (by: by, descending: descending);
}

/// The sort each status was given, saved between runs. The Sort key and the
/// list's column captions both change the one of the status that shows.
@Riverpod(keepAlive: true)
class LibrarySortChoice extends _$LibrarySortChoice {
  @override
  Future<Map<LibraryTab, LibrarySort>> build() async {
    try {
      final saved = await SharedPreferences.getInstance();
      return {for (final tab in LibraryTab.values) tab: ?_readSort(saved, tab)};
    } on Exception {
      return const {};
    }
  }

  /// A row of the Sort menu or a list caption: flips the sort on, starts any
  /// other.
  Future<void> pickSort(SortBy by) => _select(getNextSort(_now, by));

  /// One of the Sort menu's two orders: the sort's first order or flipped.
  Future<void> pickOrder({required bool first}) {
    final now = _now;
    final start = getFirstOrder(now.by);
    return _select(first ? start : (by: now.by, descending: !start.descending));
  }

  LibrarySort get _now =>
      findSort(state.value ?? const {}, ref.read(libraryTabChoiceProvider));

  Future<void> _select(LibrarySort sort) async {
    final tab = ref.read(libraryTabChoiceProvider);
    state = AsyncData({...?state.value, tab: sort});
    try {
      final saved = await SharedPreferences.getInstance();
      await saved.setString(_keyFor(tab, _sortKey), sort.by.name);
      await saved.setBool(_keyFor(tab, _sortDescendingKey), sort.descending);
    } on Exception {
      // not remembered, but it still applies
    }
  }
}

/// The sort of the status that shows.
@riverpod
LibrarySort librarySort(Ref ref) {
  final sorts = ref.watch(librarySortChoiceProvider).value ?? const {};
  return findSort(sorts, ref.watch(libraryTabChoiceProvider));
}

/// The Library's quick panels: how many are up, and how many of those are
/// on their way out.
typedef PanelCount = ({int up, int leaving});

/// How many quick panels are up. While one is, the Library keeps its rows in
/// the order they had, so an edit made in the panel does not move the row out
/// from under it; while one is up and not leaving, the other covers are grey.
@Riverpod(keepAlive: true)
class LibraryPanelOpen extends _$LibraryPanelOpen {
  @override
  PanelCount build() => (up: 0, leaving: 0);

  // a panel's mark reports after its frame, when the Library may be gone
  void opened() {
    if (ref.mounted) state = (up: state.up + 1, leaving: state.leaving);
  }

  /// A panel started to close, or turned back from closing ([leaving] false).
  void leave({bool leaving = true}) {
    if (!ref.mounted) return;
    final change = leaving ? 1 : -1;
    state = (up: state.up, leaving: state.leaving + change);
  }

  /// A panel is gone, [wasLeaving] if it had said so.
  void closed({required bool wasLeaving}) {
    if (!ref.mounted || state.up == 0) return;
    state = (up: state.up - 1, leaving: state.leaving - (wasLeaving ? 1 : 0));
  }
}

const _listShownKey = 'library.list.shown';
const _listRowHeightKey = 'library.list.rowHeight';
Set<TitleProperty>? _readProperties(SharedPreferences saved, String key) {
  final names = saved.getStringList(key);
  if (names == null) return null;
  final byName = TitleProperty.values.asNameMap();
  return {for (final name in names) ?byName[name]};
}

Future<void> _save(Future<void> Function(SharedPreferences saved) write) async {
  try {
    await write(await SharedPreferences.getInstance());
  } on Exception {
    // not remembered, but it still applies
  }
}

/// The list's Display: its columns and row height, saved between runs.
@Riverpod(keepAlive: true)
class LibraryListDisplayChoice extends _$LibraryListDisplayChoice {
  @override
  Future<ListDisplay> build() async {
    const fallback = ListDisplay();
    try {
      final saved = await SharedPreferences.getInstance();
      return ListDisplay(
        shown: _readProperties(saved, _listShownKey) ?? fallback.shown,
        rowHeight:
            RowHeight.values.asNameMap()[saved.getString(_listRowHeightKey)] ??
            fallback.rowHeight,
      );
    } on Exception {
      return fallback;
    }
  }

  ListDisplay get _now => state.value ?? const ListDisplay();

  Future<void> toggle(TitleProperty property) {
    final shown = toggleProperty(_now.shown, property);
    state = AsyncData(_now.copyWith(shown: shown));
    return _save(
      (saved) =>
          saved.setStringList(_listShownKey, [for (final p in shown) p.name]),
    );
  }

  Future<void> setRowHeight(RowHeight height) {
    state = AsyncData(_now.copyWith(rowHeight: height));
    return _save((saved) => saved.setString(_listRowHeightKey, height.name));
  }

  /// Back to the columns and row height a new list starts with.
  Future<void> reset() {
    state = const AsyncData(ListDisplay());
    return _save((saved) async {
      await saved.remove(_listShownKey);
      await saved.remove(_listRowHeightKey);
    });
  }
}

/// The Cards or the Wide view's Display: what a card shows and how many go
/// across, saved between runs, each view its own. A phone held on its side
/// ([onSide]) keeps a count of its own and shows the same.
@Riverpod(keepAlive: true)
class LibraryGridDisplayChoice extends _$LibraryGridDisplayChoice {
  String get _name => wide ? 'library.wide' : 'library.grid';
  String get _shownKey => '$_name.shown';

  // the slider's count; saved before Auto had a key of its own, a count meant
  // Auto was off
  String get _acrossName => onSide ? '$_name.side' : _name;
  String get _perRowKey => '$_acrossName.perRow';
  String get _autoKey => '$_acrossName.auto';

  // held the other way it shows the same, read again from what was saved
  void _tellOther() {
    if (!ref.mounted) return;
    ref.invalidate(
      libraryGridDisplayChoiceProvider(wide: wide, onSide: !onSide),
    );
  }

  @override
  Future<GridDisplay> build({required bool wide, bool onSide = false}) async {
    final fallback = GridDisplay.start(wide: wide);
    try {
      final saved = await SharedPreferences.getInstance();
      final kept = saved.getInt(_perRowKey);
      final count =
          kept != null &&
              kept >= fallback.fewestPerRow &&
              kept <= fallback.mostPerRow
          ? kept
          : null;
      return fallback.copyWith(
        shown: _readProperties(saved, _shownKey),
        count: count,
        auto: count == null || (saved.getBool(_autoKey) ?? false),
      );
    } on Exception {
      return fallback;
    }
  }

  GridDisplay get _now => state.value ?? GridDisplay.start(wide: wide);

  Future<void> toggle(TitleProperty property) {
    final shown = toggleProperty(_now.shown, property);
    state = AsyncData(_now.copyWith(shown: shown));
    return _save(
      (saved) =>
          saved.setStringList(_shownKey, [for (final p in shown) p.name]),
    ).then((_) => _tellOther());
  }

  /// Sets the count across, Auto left as it is.
  Future<void> setCount(int count) {
    state = AsyncData(_now.copyWith(count: count));
    final auto = _now.auto;
    // Auto too: a count with no Auto saved reads as Auto off
    return _save((saved) async {
      await saved.setInt(_perRowKey, count);
      await saved.setBool(_autoKey, auto);
    });
  }

  /// Turns Auto on or off; off starts at the count the slider shows.
  Future<void> setAuto(bool auto) {
    state = AsyncData(_now.copyWith(auto: auto));
    return _save((saved) => saved.setBool(_autoKey, auto));
  }

  /// Back to what a new view shows, on Auto; the slider keeps its count.
  Future<void> reset() {
    state = AsyncData(GridDisplay.start(wide: wide, count: _now.count));
    return _save((saved) async {
      await saved.remove(_shownKey);
      await saved.setBool(_autoKey, true);
    }).then((_) => _tellOther());
  }
}

const _layoutKey = 'library.layout';

/// The view the Library is in, saved between runs.
@Riverpod(keepAlive: true)
class LibraryLayoutChoice extends _$LibraryLayoutChoice {
  @override
  Future<LibraryLayout> build() =>
      readChoice(_layoutKey, LibraryLayout.values, LibraryLayout.grid);

  Future<void> select(LibraryLayout layout) async {
    state = AsyncData(layout);
    await saveChoice(_layoutKey, layout);
  }
}
