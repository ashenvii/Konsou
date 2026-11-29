import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../components/countdown.dart';
import '../library/entry_edits.dart';
import '../library/library_display.dart';
import '../library/library_filter.dart';
import '../library/library_row.dart';
import '../library/library_view.dart';
import '../library/load_library.dart';
import '../search/entry_search.dart';
import 'entry_actions.dart';
import 'providers.dart';
import 'toast_host.dart';

part 'library_providers.g.dart';

/// How long the Library waits after a background save before it reloads.
const libraryReloadGap = Duration(seconds: 10);

/// The shorter wait after data a screen asked for, such as a score on screen.
const libraryScreenReloadGap = Duration(milliseconds: 1500);

/// The Library's rows, reloaded at most once per gap after data changes.
@riverpod
Future<List<LibraryRow>> libraryRows(Ref ref) async {
  final services = ref.watch(servicesProvider);
  // one reload per gap, not one per save
  final slow = Countdown(onDone: ref.invalidateSelf);
  final quick = Countdown(onDone: ref.invalidateSelf);
  final listener = services.dataChanged.listen((_) {
    if (!slow.running) slow.start(libraryReloadGap);
  });
  final screenListener = services.screenDataChanged.listen((_) {
    if (!quick.running) quick.start(libraryScreenReloadGap);
  });
  ref.onDispose(() {
    slow.dispose();
    quick.dispose();
    listener.cancel();
    screenListener.cancel();
  });
  final databases = services.databases;
  return loadLibraryRows(databases, await readTitleLanguage(databases.record));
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
    onEdited: () => ref.invalidate(libraryRowsProvider),
  );
}

/// The status tab the Library shows.
@Riverpod(keepAlive: true)
class LibraryTabChoice extends _$LibraryTabChoice {
  @override
  LibraryTab build() => LibraryTab.all;

  void select(LibraryTab tab) {
    state = tab;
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
  return search.findEntries(query).toSet();
}

/// The entry the pointer is over, for the keys that act on a row.
@Riverpod(keepAlive: true)
class LibraryHoveredRow extends _$LibraryHoveredRow {
  @override
  String? build() => null;

  void set(String entryId) => state = entryId;

  void clear(String entryId) {
    if (state == entryId) state = null;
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
}

/// Whether the filter bar shows under the Library's heading. Filters still
/// apply while it is hidden; the Filter key counts them.
@Riverpod(keepAlive: true)
class LibraryFilterBarOpen extends _$LibraryFilterBarOpen {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

const _sortKey = 'library.sort';
const _sortDescendingKey = 'library.sortDescending';

/// The Library's one sort, saved between runs. The grid's Ordering chips and
/// the list's column captions both change it.
@Riverpod(keepAlive: true)
class LibrarySortChoice extends _$LibrarySortChoice {
  @override
  Future<LibrarySort> build() async {
    try {
      final saved = await SharedPreferences.getInstance();
      final name = saved.getString(_sortKey);
      // the sort menu saved A to Z as title
      final by = name == 'title'
          ? SortBy.name
          : SortBy.values.asNameMap()[name];
      if (by == null) return recentFirst;
      final descending = saved.getBool(_sortDescendingKey);
      return descending == null
          ? firstOrder(by)
          : (by: by, descending: descending);
    } on Exception {
      return recentFirst;
    }
  }

  /// An Ordering chip: flips the sort on, starts any other.
  Future<void> pickOrdering(SortBy by) =>
      _select(nextOrderingSort(state.value ?? recentFirst, by));

  /// A list caption: first order, flipped, then off back to Recent.
  Future<void> pickCaption(SortBy by) =>
      _select(nextCaptionSort(state.value ?? recentFirst, by));

  Future<void> _select(LibrarySort sort) async {
    state = AsyncData(sort);
    try {
      final saved = await SharedPreferences.getInstance();
      await saved.setString(_sortKey, sort.by.name);
      await saved.setBool(_sortDescendingKey, sort.descending);
    } on Exception {
      // not remembered, but it still applies
    }
  }
}

/// How many quick panels are open. While one is, the Library keeps its rows
/// in the order they had, so an edit made in the panel does not move the row
/// out from under it.
@Riverpod(keepAlive: true)
class LibraryPanelOpen extends _$LibraryPanelOpen {
  @override
  int build() => 0;

  // a panel's mark reports after its frame, when the Library may be gone
  void opened() {
    if (ref.mounted) state++;
  }

  void closed() {
    if (ref.mounted && state > 0) state--;
  }
}

const _listShownKey = 'library.list.shown';
const _listColumnNamesKey = 'library.list.columnNames';
const _listRowHeightKey = 'library.list.rowHeight';
const _gridShownKey = 'library.grid.shown';
const _gridCardsKey = 'library.grid.cardsPerRow';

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

/// The list's Display: its columns, column names and row height, saved
/// between runs.
@Riverpod(keepAlive: true)
class LibraryListDisplayChoice extends _$LibraryListDisplayChoice {
  @override
  Future<ListDisplay> build() async {
    const fallback = ListDisplay();
    try {
      final saved = await SharedPreferences.getInstance();
      return ListDisplay(
        shown: _readProperties(saved, _listShownKey) ?? fallback.shown,
        columnNames: saved.getBool(_listColumnNamesKey) ?? fallback.columnNames,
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

  Future<void> toggleColumnNames() {
    final on = !_now.columnNames;
    state = AsyncData(_now.copyWith(columnNames: on));
    return _save((saved) => saved.setBool(_listColumnNamesKey, on));
  }

  Future<void> setRowHeight(RowHeight height) {
    state = AsyncData(_now.copyWith(rowHeight: height));
    return _save((saved) => saved.setString(_listRowHeightKey, height.name));
  }
}

/// The grid's Display: what a card shows and how many cards go across,
/// saved between runs.
@Riverpod(keepAlive: true)
class LibraryGridDisplayChoice extends _$LibraryGridDisplayChoice {
  @override
  Future<GridDisplay> build() async {
    const fallback = GridDisplay();
    try {
      final saved = await SharedPreferences.getInstance();
      final cards = saved.getInt(_gridCardsKey);
      return GridDisplay(
        shown: _readProperties(saved, _gridShownKey) ?? fallback.shown,
        cardsPerRow:
            cards != null &&
                cards >= GridDisplay.fewestCards &&
                cards <= GridDisplay.mostCards
            ? cards
            : null,
      );
    } on Exception {
      return fallback;
    }
  }

  GridDisplay get _now => state.value ?? const GridDisplay();

  Future<void> toggle(TitleProperty property) {
    final shown = toggleProperty(_now.shown, property);
    state = AsyncData(_now.withShown(shown));
    return _save(
      (saved) =>
          saved.setStringList(_gridShownKey, [for (final p in shown) p.name]),
    );
  }

  /// Null goes back to as many as fit.
  Future<void> setCardsPerRow(int? cards) {
    state = AsyncData(_now.withCardsPerRow(cards));
    return _save(
      (saved) => cards == null
          ? saved.remove(_gridCardsKey)
          : saved.setInt(_gridCardsKey, cards),
    );
  }
}

const _layoutKey = 'library.layout';

/// Grid or list, saved between runs.
@Riverpod(keepAlive: true)
class LibraryLayoutChoice extends _$LibraryLayoutChoice {
  @override
  Future<LibraryLayout> build() =>
      _readChoice(_layoutKey, LibraryLayout.values, LibraryLayout.grid);

  Future<void> select(LibraryLayout layout) async {
    state = AsyncData(layout);
    await _saveChoice(_layoutKey, layout);
  }
}

Future<T> _readChoice<T extends Enum>(
  String key,
  List<T> values,
  T fallback,
) async {
  try {
    final saved = (await SharedPreferences.getInstance()).getString(key);
    return values.asNameMap()[saved] ?? fallback;
  } on Exception {
    return fallback;
  }
}

Future<void> _saveChoice(String key, Enum choice) async {
  try {
    await (await SharedPreferences.getInstance()).setString(key, choice.name);
  } on Exception {
    // not remembered, but it still applies
  }
}
