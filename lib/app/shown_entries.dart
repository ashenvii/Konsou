import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/databases.dart';
import '../data/record_database.dart' show Entry, RecordDatabase;
import '../design/timings.dart';
import '../detail/strip_title.dart';
import '../detail/title_entry.dart';
import '../library/entry_status.dart';
import '../net/log.dart';
import 'library_providers.dart';
import 'providers.dart';

part 'shown_entries.g.dart';

/// An entry's status, episode count and score as every screen shows it.
typedef ShownValues = ({
  String entryId,
  EntryStatus status,
  int episodes,
  int? score,
});

typedef _Saved = ({
  EntryStatus status,
  int episodes,
  int? score,
  int? malId,
  int updatedAt,
});

typedef _Press = ({EntryStatus status, int episodes, int serial});

typedef _ScorePress = ({int? score, int serial});

/// Every entry as the screens show it: a press not saved yet over the saved
/// values, and absent while its removal waits on its toast.
class ShownEntries {
  const ShownEntries._(
    this._saved,
    this._titles,
    this._pressed,
    this._scored,
    this._removing,
    this.gone,
    this._turns,
    this.read,
  );

  final Map<String, _Saved> _saved;
  final Map<int, List<String>> _titles;
  final Map<String, _Press> _pressed;
  final Map<String, _ScorePress> _scored;
  final Set<String> _removing;

  /// The entries removed for good, which a list read earlier may still
  /// hold.
  final Set<String> gone;

  /// The entries off the list that a list read earlier may still hold: a
  /// removal waiting on its toast, or one [gone] for good. An entry the map
  /// has not read yet is not among them.
  Set<String> get removed => {..._removing, ...gone};

  final Map<String, int> _turns;

  /// How many times the entry's count was changed by something else than a
  /// press here, as sync does: the number turns over with each.
  int countTurns(String entryId) => _turns[entryId] ?? 0;

  /// Whether the saved entries are in. Until a first read lands, only the
  /// entries written through since are; for the rest, a screen's [own] copy
  /// stands in, with presses over it and removals taking it off.
  final bool read;

  /// The entry as shown, or null when it is not on the list or its removal
  /// waits on its toast. [own] is the caller's copy, used until [read].
  ShownValues? findEntry(String entryId, {ShownValues? own}) {
    final saved = _saved[entryId];
    final base = saved != null
        ? (status: saved.status, episodes: saved.episodes, score: saved.score)
        : read || own == null || gone.contains(entryId)
        ? null
        : (status: own.status, episodes: own.episodes, score: own.score);
    if (base == null || _removing.contains(entryId)) return null;
    final press = _pressed[entryId];
    final scored = _scored[entryId];
    return (
      entryId: entryId,
      status: press?.status ?? base.status,
      episodes: press?.episodes ?? base.episodes,
      score: scored == null ? base.score : scored.score,
    );
  }

  /// The entry of the MAL title [malId] as shown, or null when the title is
  /// not on the list. A title on two entries is the one edited last, as on
  /// its page. [own] is the caller's copy, used until [read].
  ShownValues? findTitle(int malId, {ShownValues? own}) {
    for (final entryId in _titles[malId] ?? const <String>[]) {
      if (findEntry(entryId) case final shown?) return shown;
    }
    // once read, or once the map knows the entry's title, an entry is under
    // its own title, whatever the copy says
    if (read || own == null || _saved[own.entryId]?.malId != null) return null;
    return findEntry(own.entryId, own: own);
  }
}

/// [title]'s own entry, for a screen to hand the shown entry map as its copy,
/// or null when the title is off the list.
ShownValues? buildOwnEntry(StripTitle title, {int? score}) {
  final entryId = title.entryId;
  final status = title.status;
  if (entryId == null || status == null) return null;
  return (
    entryId: entryId,
    status: status,
    episodes: title.episodesWatched,
    score: score,
  );
}

/// [entry] as shown, an edit not saved yet included. The page's own copy until
/// the shown entries are read.
ShownValues watchShownEntry(WidgetRef ref, TitleEntry entry) {
  final own = (
    entryId: entry.entryId,
    status: entry.status,
    episodes: entry.episodesWatched,
    score: entry.score,
  );
  return ref.watch(
        shownEntryProvider.select(
          (map) => map.value?.findEntry(own.entryId, own: own),
        ),
      ) ??
      own;
}

// how many times a first read that failed is tried again, as Riverpod tries
// a provider that fails
const _readTries = 10;

/// The one shown entry of every entry, kept for the life of the app. Presses
/// lie over it until their save writes the saved values through; writes the
/// app did not make come in through the database's table updates.
@Riverpod(keepAlive: true)
class ShownEntry extends _$ShownEntry {
  var _saved = <String, _Saved>{};
  // each title's entries, the one edited last first
  var _titles = <int, List<String>>{};
  var _pressed = <String, _Press>{};
  var _scored = <String, _ScorePress>{};
  var _removing = <String>{};
  // entries removed for good, which a list read earlier may still hold
  var _gone = <String>{};
  var _turns = <String, int>{};
  var _serial = 0;
  var _loaded = false;
  // the saved entries are in
  var _savedIn = false;
  // a first read that failed, tried again
  Timer? _retry;

  // write-throughs are counted, so a read that began before one does not put
  // back the older values it found
  var _writes = 0;
  final _writtenAt = <String, int>{};

  // a read of an earlier build lands in nothing
  var _build = 0;
  var _reading = false;
  var _readAgain = false;

  @override
  Future<ShownEntries> build() async {
    // presses stay: their saves still write them through
    _saved = {};
    _titles = {};
    _loaded = false;
    _savedIn = false;
    _retry?.cancel();
    _writtenAt.clear();
    final run = ++_build;
    _reading = false;
    _readAgain = false;
    final record = ref.watch(servicesProvider).databases.record;
    // drift reports a transaction's writes once, after it commits
    final listener = record
        .tableUpdates(
          TableUpdateQuery.onAllTables([record.entry, record.entryReference]),
        )
        .listen(
          (_) => _reread().catchError((Object error, StackTrace stack) {
            logError('entries', 'shown entries read failed', error, stack);
          }),
        );
    ref.onDispose(() {
      listener.cancel();
      _retry?.cancel();
    });
    ref.listen(libraryRemovingProvider, (_, removing) {
      _removing = removing;
      _publish();
    }, fireImmediately: true);
    try {
      await _reread();
    } catch (error, stack) {
      // presses and removals still show while the read is tried again
      logError('entries', 'shown entries read failed', error, stack);
      _readLater(run, Timings.entriesReadRetry);
    }
    _loaded = true;
    return _snapshot();
  }

  // tries the read of [build] again after [wait], and again, waiting twice as
  // long, until one lands or [_readTries] have failed, as Riverpod tries a
  // provider that fails. The first failure is logged, the same one again is
  // not; a table update still reads
  void _readLater(int build, Duration wait, {int tried = 0}) {
    _retry = Timer(wait, () async {
      if (build != _build || !ref.mounted || _savedIn) return;
      try {
        await _reread();
      } catch (_) {
        // tried again below
      }
      if (build != _build || !ref.mounted || _savedIn) return;
      if (tried + 1 >= _readTries) return;
      final longer = wait * 2;
      _readLater(
        build,
        longer > Timings.entriesReadRetryMost
            ? Timings.entriesReadRetryMost
            : longer,
        tried: tried + 1,
      );
    });
  }

  /// Shows [status] and [episodes] for the entry before they are saved;
  /// returns the serial of this press.
  int press(String entryId, EntryStatus status, int episodes) {
    final serial = ++_serial;
    _pressed = {
      ..._pressed,
      entryId: (status: status, episodes: episodes, serial: serial),
    };
    _publish();
    return serial;
  }

  /// Shows [score] for the entry before it is saved; returns the serial of
  /// this press.
  int pressScore(String entryId, int? score) {
    final serial = ++_serial;
    _scored = {..._scored, entryId: (score: score, serial: serial)};
    _publish();
    return serial;
  }

  /// Lets go of the press with [serial], unless a newer press replaced it.
  void drop(String entryId, int serial) {
    if (_let(entryId, serial)) _publish();
  }

  /// Puts what a save left in the record into the map and lets go of the
  /// press with [serial] in the same step. [malId] is the title of an entry
  /// just added.
  void write(Entry saved, {int? serial, int? malId}) {
    final entryId = saved.entryId;
    _writtenAt[entryId] = ++_writes;
    final title = malId ?? _saved[entryId]?.malId;
    _saved = {
      ..._saved,
      entryId: (
        status: EntryStatus.parse(saved.status),
        episodes: saved.episodesWatched,
        score: saved.score,
        malId: title,
        updatedAt: saved.updatedAt ?? 0,
      ),
    };
    if (title != null) {
      _titles = {
        ..._titles,
        title: _place([...?_titles[title]], entryId, _saved),
      };
    }
    if (serial != null) _let(entryId, serial);
    _publish();
  }

  /// Takes entries removed for good out of the map at once.
  void forget(List<String> entryIds) {
    for (final entryId in entryIds) {
      _writtenAt[entryId] = ++_writes;
    }
    _saved = {..._saved}
      ..removeWhere((entryId, _) => entryIds.contains(entryId));
    _gone = {..._gone, ...entryIds};
    _publish();
  }

  bool _let(String entryId, int serial) {
    var changed = false;
    if (_pressed[entryId]?.serial == serial) {
      _pressed = {..._pressed}..remove(entryId);
      changed = true;
    }
    if (_scored[entryId]?.serial == serial) {
      _scored = {..._scored}..remove(entryId);
      changed = true;
    }
    return changed;
  }

  ShownEntries _snapshot() => ShownEntries._(
    _saved,
    _titles,
    _pressed,
    _scored,
    _removing,
    _gone,
    _turns,
    _savedIn,
  );

  void _publish() {
    if (_loaded && ref.mounted) state = AsyncData(_snapshot());
  }

  // one read at a time; updates that come while one runs are read once after
  Future<void> _reread() async {
    if (_reading) {
      _readAgain = true;
      return;
    }
    final build = _build;
    _reading = true;
    try {
      do {
        _readAgain = false;
        await _read(build);
      } while (_readAgain && ref.mounted && build == _build);
    } finally {
      if (build == _build) _reading = false;
    }
    // does nothing for the first read, which build publishes itself
    if (build == _build) _publish();
  }

  Future<void> _read(int build) async {
    final start = _writes;
    // on an isolate of its own: several thousand rows never hold up a frame,
    // and the maps come back without being copied
    final read = await ref
        .read(servicesProvider)
        .databases
        .record
        .computeWithDatabase(
          connect: RecordDatabase.new,
          computation: _readSaved,
        );
    if (build != _build) return;
    final saved = read.saved;
    final titles = read.titles;
    _writtenAt.removeWhere((entryId, at) {
      if (at <= start) return true;
      // another writer may have saved after the write-through read its
      // entry, so one more read, begun after it, has the last word
      _readAgain = true;
      final written = _saved[entryId];
      if (written == null) {
        saved.remove(entryId);
        for (final ids in titles.values) {
          ids.remove(entryId);
        }
      } else {
        saved[entryId] = written;
        if (written.malId case final malId?) {
          titles[malId] = _place(titles[malId] ?? [], entryId, saved);
        }
      }
      return false;
    });
    // against what was shown: the save of a press changes nothing on screen
    final turned = [
      if (_savedIn)
        for (final MapEntry(key: id, value: was) in _saved.entries)
          if (saved[id]?.episodes case final now?
              when _pressed[id] == null && now != was.episodes)
            id,
    ];
    if (turned.isNotEmpty) {
      _turns = {..._turns, for (final id in turned) id: (_turns[id] ?? 0) + 1};
    }
    _saved = saved;
    _titles = titles;
    _savedIn = true;
    // an entry saved again, as a new import or sync can, is back
    if (_gone.any(saved.containsKey)) {
      _gone = _gone.difference(saved.keys.toSet());
    }
  }
}

Future<({Map<String, _Saved> saved, Map<int, List<String>> titles})> _readSaved(
  RecordDatabase record,
) async {
  final rows = await record
      .customSelect(
        'SELECT entry.entry_id, entry.status, entry.episodes_watched, '
        'entry.score, entry.updated_at, reference.provider_id AS mal_id '
        'FROM entry LEFT JOIN $malReferenceJoin '
        // a title on two entries goes to the one edited last, as its page
        'ORDER BY entry.updated_at DESC, entry.entry_id',
      )
      .get();
  final saved = <String, _Saved>{};
  final titles = <int, List<String>>{};
  for (final row in rows) {
    final entryId = row.read<String>('entry_id');
    final malId = row.readNullable<int>('mal_id');
    saved[entryId] = (
      status: EntryStatus.parse(row.read<String>('status')),
      episodes: row.read<int>('episodes_watched'),
      score: row.readNullable<int>('score'),
      malId: malId,
      updatedAt: row.read<int>('updated_at'),
    );
    if (malId != null) titles.putIfAbsent(malId, () => []).add(entryId);
  }
  return (saved: saved, titles: titles);
}

// [ids] with [entryId] placed among them by when each was edited, the one
// edited last first, as a title's page picks its entry
List<String> _place(
  List<String> ids,
  String entryId,
  Map<String, _Saved> saved,
) {
  final others = [
    for (final id in ids)
      if (id != entryId) id,
  ];
  final time = saved[entryId]!.updatedAt;
  final at = others.indexWhere((id) => (saved[id]?.updatedAt ?? 0) < time);
  return others..insert(at < 0 ? others.length : at, entryId);
}
