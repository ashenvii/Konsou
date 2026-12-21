import 'package:drift/drift.dart';

import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/generate_id.dart';
import '../data/record_database.dart';
import 'aired_episodes.dart';
import 'earlier_titles.dart';
import 'entry_status.dart';

/// Whether an edit went through, and why not.
enum EditResult { done, notAiredYet, stillAiring, notWatching, notCompleted }

/// Puts an edit back.
class UndoEdit {
  const UndoEdit(this.run);

  final Future<void> Function() run;
}

/// What an earlier-titles mark did: how many titles it changed, and the way
/// back.
class EarlierMark {
  const EarlierMark(this.undo, this.applied, this.added, this.saved);

  final UndoEdit undo;
  final int applied;

  /// The entries it made, for the titles not on the list.
  final List<String> added;

  /// Each title's entry as it was saved, by MAL id, read in the same
  /// transaction, so it is known the moment the marking is.
  final Map<int, Entry> saved;
}

/// Setting key: on a finish, mark earlier titles without asking.
const autoMarkEarlierKey = 'auto_mark_earlier';

/// Why a title with MAL's airing status [airing] cannot be set to [target],
/// or null when it can.
EditResult? findAiringLock(String? airing, EntryStatus target) {
  if (airing == 'not_yet_aired' &&
      const {
        EntryStatus.watching,
        EntryStatus.rewatching,
        EntryStatus.completed,
      }.contains(target)) {
    return EditResult.notAiredYet;
  }
  if (airing == 'currently_airing' && target == EntryStatus.completed) {
    return EditResult.stillAiring;
  }
  return null;
}

/// What the episode and status rules read of an entry: its status and count,
/// the total MAL gives, the episodes out so far and MAL's airing status.
typedef EntryFacts = ({
  EntryStatus status,
  int episodes,
  int? total,
  int? aired,
  String? airing,
});

/// What setting the episode count to [count] does to an entry with [facts]:
/// the count and status it ends at, and whether it goes through. Nothing
/// changes when the count stays or the edit is refused. The count is held to
/// the total, reaching it finishes the title, and a count past what has
/// aired is refused.
({int episodes, EntryStatus status, EditResult result}) planEpisodes(
  EntryFacts facts,
  int count,
) {
  final unchanged = (
    episodes: facts.episodes,
    status: facts.status,
    result: EditResult.done,
  );
  if (!facts.status.isWatching) {
    return (
      episodes: facts.episodes,
      status: facts.status,
      result: EditResult.notWatching,
    );
  }
  final total = facts.total;
  final episodes = count < 0
      ? 0
      : total != null && count > total
      ? total
      : count;
  if (episodes == facts.episodes) return unchanged;
  final aired = facts.aired;
  if (aired != null && episodes > aired && episodes > facts.episodes) {
    return (
      episodes: facts.episodes,
      status: facts.status,
      result: EditResult.notAiredYet,
    );
  }
  final finishes = total != null && episodes >= total;
  final locked = finishes
      ? findAiringLock(facts.airing, EntryStatus.completed)
      : null;
  return (
    episodes: episodes,
    status: finishes && locked == null ? EntryStatus.completed : facts.status,
    result: locked ?? EditResult.done,
  );
}

/// What setting [target] does to an entry with [facts]: the count and status
/// it ends at, and whether it goes through. Finishing fills the count; a
/// finished title set to Rewatching starts again from none.
({int episodes, EntryStatus status, EditResult result}) planStatus(
  EntryFacts facts,
  EntryStatus target,
) {
  final unchanged = (
    episodes: facts.episodes,
    status: facts.status,
    result: EditResult.done,
  );
  if (facts.status == target) return unchanged;
  if (target == EntryStatus.rewatching &&
      facts.status == EntryStatus.completed) {
    return (episodes: 0, status: target, result: EditResult.done);
  }
  final locked = findAiringLock(facts.airing, target);
  if (locked != null) {
    return (episodes: facts.episodes, status: facts.status, result: locked);
  }
  final total = facts.total;
  final filled = total == null || total < facts.episodes
      ? facts.episodes
      : total;
  return (
    episodes: target == EntryStatus.completed ? filled : facts.episodes,
    status: target,
    result: EditResult.done,
  );
}

/// Every change to an entry, with its rules and its undo.
class EntryEdits {
  EntryEdits({
    required this.databases,
    this.onChanged,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Databases databases;
  final void Function()? onChanged;
  final DateTime Function() _now;

  RecordDatabase get _record => databases.record;

  Future<EditResult> setStatus(String entryId, EntryStatus target) async {
    final facts = await _readFacts(entryId);
    if (facts.status == target) return EditResult.done;
    if (target == EntryStatus.rewatching &&
        facts.status == EntryStatus.completed) {
      return rewatch(entryId);
    }
    final locked = findAiringLock(facts.airing, target);
    if (locked != null) return locked;
    await _edit((time) async {
      final finishing = target == EntryStatus.completed;
      final episodes = finishing
          ? _maxOf(facts.total, facts.episodesWatched)
          : facts.episodesWatched;
      await _writeProgress(
        entryId,
        time,
        status: target,
        episodes: episodes,
        startedAt: target == EntryStatus.watching ? _firstStart(facts) : null,
      );
      if (finishing) {
        await _logCompletion(entryId, facts, episodes);
      } else if (facts.status == EntryStatus.completed) {
        await _takeBackLastCompletion(entryId, time);
      }
    });
    return EditResult.done;
  }

  Future<EditResult> addEpisode(String entryId) async {
    final facts = await _readFacts(entryId);
    return setEpisodes(entryId, facts.episodesWatched + 1);
  }

  /// One episode less, read from the saved count, so quick presses each take
  /// one off; none is the least.
  Future<EditResult> removeEpisode(String entryId) async {
    final facts = await _readFacts(entryId);
    return setEpisodes(entryId, facts.episodesWatched - 1);
  }

  /// Sets the episode count of a title being watched. Reaching the total
  /// completes it; a count past what has aired is refused.
  Future<EditResult> setEpisodes(String entryId, int count) async {
    final facts = await _readFacts(entryId);
    final plan = planEpisodes(_episodeFacts(facts), count);
    if (plan.episodes == facts.episodesWatched) return plan.result;
    await _edit((time) async {
      await _writeProgress(
        entryId,
        time,
        status: plan.status,
        episodes: plan.episodes,
        startedAt: _firstStart(facts),
      );
      if (plan.status == EntryStatus.completed) {
        await _logCompletion(entryId, facts, plan.episodes);
      }
    });
    return plan.result;
  }

  /// What an edit's rules read of the entry, as it is saved now.
  Future<EntryFacts> readFacts(String entryId) async =>
      _episodeFacts(await _readFacts(entryId));

  EntryFacts _episodeFacts(_Facts facts) => (
    status: facts.status,
    episodes: facts.episodesWatched,
    total: facts.total,
    aired: facts.countAired(_now()),
    airing: facts.airing,
  );

  Future<EditResult> uncheck(String entryId) async {
    final facts = await _readFacts(entryId);
    if (facts.status != EntryStatus.completed) return EditResult.done;
    return setStatus(
      entryId,
      facts.episodesWatched > 0 ? EntryStatus.watching : EntryStatus.planned,
    );
  }

  Future<EditResult> rewatch(String entryId) async {
    final facts = await _readFacts(entryId);
    if (facts.status != EntryStatus.completed) return EditResult.notCompleted;
    await _edit((time) async {
      await _writeProgress(
        entryId,
        time,
        status: EntryStatus.rewatching,
        episodes: 0,
      );
    });
    return EditResult.done;
  }

  Future<void> remove(List<String> entryIds) async {
    if (entryIds.isEmpty) return;
    await _edit((time) async {
      for (final id in entryIds) {
        final withId = [Variable.withString(id)];
        for (final table in [
          'completion',
          'completion_removal',
          'alert',
          'alert_removal',
          'details.match_suggestion',
          'details.match_attempt',
          'details.franchise_link',
        ]) {
          await _record.customUpdate(
            'DELETE FROM $table WHERE entry_id = ?',
            variables: withId,
            updates: {},
          );
        }
        // references and declines go with the entry
        await (_record.delete(
          _record.entry,
        )..where((row) => row.entryId.equals(id))).go();
        await _record
            .into(_record.deletion)
            .insertOnConflictUpdate(
              DeletionCompanion.insert(entryId: id, deletedAt: time),
            );
      }
    });
  }

  Future<UndoEdit> snapshot(List<String> entryIds) async {
    final entries = await (_record.select(
      _record.entry,
    )..where((row) => row.entryId.isIn(entryIds))).get();
    final watches = await (_record.select(
      _record.completion,
    )..where((row) => row.entryId.isIn(entryIds))).get();
    return UndoEdit(() => _restore(entries, watches));
  }

  Future<void> _restore(List<Entry> entries, List<Completion> watches) async {
    if (entries.isEmpty) return;
    final ids = {for (final entry in entries) entry.entryId};
    await _edit((time) async {
      for (final entry in entries) {
        await (_record.update(
          _record.entry,
        )..where((row) => row.entryId.equals(entry.entryId))).write(
          EntryCompanion(
            status: Value(entry.status),
            episodesWatched: Value(entry.episodesWatched),
            startedAt: Value(entry.startedAt),
            progressChangedAt: Value(time),
          ),
        );
      }
      final kept = {for (final watch in watches) _keyWatch(watch)};
      for (final watch in await (_record.select(
        _record.completion,
      )..where((row) => row.entryId.isIn(ids))).get()) {
        if (!kept.contains(_keyWatch(watch))) {
          await _removeWatch(watch, time);
        }
      }
      for (final watch in watches) {
        // a watch put back is no longer taken back; once that mark has
        // synced, the next merge drops the watch again
        await (_record.delete(_record.completionRemoval)..where(
              (row) =>
                  row.entryId.equals(watch.entryId) &
                  row.watchNumber.equals(watch.watchNumber) &
                  row.completedAt.equals(watch.completedAt),
            ))
            .go();
        await _record
            .into(_record.completion)
            .insert(watch, mode: InsertMode.insertOrIgnore);
      }
    });
  }

  // a watch taken back leaves a mark, so sync does not bring it back
  Future<void> _removeWatch(Completion watch, int time) async {
    await _record
        .into(_record.completionRemoval)
        .insert(
          CompletionRemovalCompanion.insert(
            entryId: watch.entryId,
            watchNumber: watch.watchNumber,
            completedAt: watch.completedAt,
            removedAt: time,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await (_record.delete(_record.completion)..where(
          (row) =>
              row.entryId.equals(watch.entryId) &
              row.watchNumber.equals(watch.watchNumber),
        ))
        .go();
  }

  Future<void> setScore(String entryId, int? score) async {
    await _edit((time) async {
      await _writeEntry(
        entryId,
        EntryCompanion(score: Value(score), scoreChangedAt: Value(time)),
      );
    });
  }

  Future<void> setNotes(String entryId, String text) async {
    final notes = text.trim().isEmpty ? null : text;
    final entry = await _readEntry(entryId);
    if (entry == null || entry.notes == notes) return;
    await _edit((time) async {
      await _writeEntry(
        entryId,
        EntryCompanion(notes: Value(notes), notesChangedAt: Value(time)),
      );
    });
  }

  Future<void> setStartedDate(String entryId, DateTime? date) async {
    final startedAt = date?.millisecondsSinceEpoch;
    final entry = await _readEntry(entryId);
    if (entry == null || entry.startedAt == startedAt) return;
    await _edit((time) async {
      await _writeEntry(
        entryId,
        EntryCompanion(
          startedAt: Value(startedAt),
          progressChangedAt: Value(time),
        ),
      );
    });
  }

  // one edit time for all of it, then one reload
  Future<void> _edit(Future<void> Function(int time) write) async {
    await _record.transaction(
      () async => write(await readEditTime(_record, _now())),
    );
    onChanged?.call();
  }

  // null once removed: the Detail page stays open after a remove
  Future<Entry?> _readEntry(String entryId) => (_record.select(
    _record.entry,
  )..where((row) => row.entryId.equals(entryId))).getSingleOrNull();

  Future<String?> _findEntryOf(int malId) async {
    final row =
        await (_record.select(_record.entryReference)
              ..where(
                (row) =>
                    row.provider.equals('mal') & row.providerId.equals(malId),
              )
              ..limit(1))
            .getSingleOrNull();
    return row?.entryId;
  }

  Future<void> _writeEntry(String entryId, EntryCompanion changes) =>
      (_record.update(
        _record.entry,
      )..where((row) => row.entryId.equals(entryId))).write(changes);

  /// Sets each earlier title to [status]. Completed fills the episode count
  /// and logs an estimated completion; any other status only sets the status
  /// and keeps the episodes. Titles a lock forbids are skipped and not counted.
  ///
  /// [withName] saves each added title's name on its new entry, so a title
  /// added from a search is readable before its details come in.
  Future<EarlierMark> markEarlier(
    List<EarlierTitle> titles, {
    EntryStatus status = EntryStatus.completed,
    bool withName = false,
  }) async {
    // a title the caller saw as not on the list may have been added since,
    // by a second quick press
    final known = {
      for (final title in titles)
        title.malId: title.entryId ?? await _findEntryOf(title.malId),
    };
    final onList = [for (final entryId in known.values) ?entryId];
    final restore = await snapshot(onList);
    final created = <String>[];
    final saved = <int, Entry>{};
    var applied = 0;
    await _edit((time) async {
      for (final title in titles) {
        var entryId = known[title.malId];
        if (entryId == null) {
          entryId = known[title.malId] = generateId();
          created.add(entryId);
          await _record
              .into(_record.entry)
              .insert(
                EntryCompanion.insert(
                  entryId: entryId,
                  status: EntryStatus.planned.value,
                  addedAt: _now().millisecondsSinceEpoch,
                  progressChangedAt: time,
                  name: withName ? Value(title.name) : const Value.absent(),
                ),
              );
          await _record
              .into(_record.entryReference)
              .insert(
                EntryReferenceCompanion.insert(
                  entryId: entryId,
                  provider: 'mal',
                  providerId: title.malId,
                ),
              );
        }
        final facts = await _readFacts(entryId);
        if (facts.status == status) continue;
        if (findAiringLock(facts.airing, status) != null) continue;
        if (status == EntryStatus.completed) {
          final episodes = _maxOf(
            title.episodes ?? facts.total,
            facts.episodesWatched,
          );
          await _writeProgress(
            entryId,
            time,
            status: EntryStatus.completed,
            episodes: episodes,
          );
          await _logCompletion(entryId, facts, episodes, estimated: true);
        } else {
          if (facts.status == EntryStatus.completed) {
            await _takeBackLastCompletion(entryId, time);
          }
          await _writeProgress(
            entryId,
            time,
            status: status,
            episodes: facts.episodesWatched,
          );
        }
        applied++;
      }
      for (final MapEntry(key: malId, value: entryId) in known.entries) {
        saved[malId] = (await _readEntry(entryId!))!;
      }
    });
    return EarlierMark(
      UndoEdit(() async {
        await restore.run();
        await remove(created);
      }),
      applied,
      created,
      saved,
    );
  }

  Future<UndoEdit> saveEarlierUnmarked(
    String entryId,
    List<EarlierTitle> titles,
  ) async {
    // reminders already kept stay if this is undone; only new ones go
    final before = {
      for (final alert
          in await (_record.select(_record.alert)..where(
                (alert) =>
                    alert.entryId.equals(entryId) &
                    alert.type.equals('earlier_unmarked'),
              ))
              .get())
        alert.relatedProviderId,
    };
    final added = [
      for (final title in titles)
        if (!before.contains(title.malId)) title.malId,
    ];
    await _record.transaction(() async {
      for (final title in titles) {
        await _record
            .into(_record.alert)
            .insert(
              AlertCompanion.insert(
                entryId: entryId,
                relatedProvider: 'mal',
                relatedProviderId: title.malId,
                type: 'earlier_unmarked',
                createdAt: _now().millisecondsSinceEpoch,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    });
    onChanged?.call();
    return UndoEdit(
      () => _edit((time) async {
        final newOnes =
            _record.alert.entryId.equals(entryId) &
            _record.alert.type.equals('earlier_unmarked') &
            _record.alert.relatedProviderId.isIn(added);
        // a mark for each, so sync does not bring them back
        for (final alert in await (_record.select(
          _record.alert,
        )..where((_) => newOnes)).get()) {
          await _record
              .into(_record.alertRemoval)
              .insert(
                AlertRemovalCompanion.insert(
                  entryId: alert.entryId,
                  relatedProvider: alert.relatedProvider,
                  relatedProviderId: alert.relatedProviderId,
                  type: alert.type,
                  createdAt: alert.createdAt,
                  removedAt: time,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
        await (_record.delete(_record.alert)..where((_) => newOnes)).go();
      }),
    );
  }

  Future<bool> readAutoMarkEarlier() async =>
      await _record.readSetting(autoMarkEarlierKey) == 'true';

  Future<void> _writeProgress(
    String entryId,
    int time, {
    required EntryStatus status,
    required int episodes,
    int? startedAt,
  }) => _writeEntry(
    entryId,
    EntryCompanion(
      status: Value(status.value),
      episodesWatched: Value(episodes),
      progressChangedAt: Value(time),
      startedAt: startedAt == null ? const Value.absent() : Value(startedAt),
    ),
  );

  // an entry resumed with episodes already watched did not start today
  int? _firstStart(_Facts facts) =>
      facts.startedAt == null && facts.episodesWatched == 0
      ? _now().millisecondsSinceEpoch
      : null;

  Future<void> _logCompletion(
    String entryId,
    _Facts facts,
    int episodes, {
    bool estimated = false,
  }) async {
    final latest = await _lastWatchNumber(entryId);
    final seconds = facts.secondsPerEpisode;
    await _record
        .into(_record.completion)
        .insert(
          CompletionCompanion.insert(
            entryId: entryId,
            watchNumber: latest == null ? 0 : latest + 1,
            completedAt: _now().millisecondsSinceEpoch,
            episodesWatched: Value(episodes),
            minutesPerEpisode: Value(
              seconds == null || seconds <= 0 ? null : (seconds / 60).round(),
            ),
            isEstimated: Value(estimated),
          ),
        );
  }

  Future<void> _takeBackLastCompletion(String entryId, int time) async {
    final latest = await _lastWatchNumber(entryId);
    if (latest == null) return;
    final watch =
        await (_record.select(_record.completion)..where(
              (row) =>
                  row.entryId.equals(entryId) & row.watchNumber.equals(latest),
            ))
            .getSingle();
    await _removeWatch(watch, time);
  }

  Future<int?> _lastWatchNumber(String entryId) async {
    final rows = await _record
        .customSelect(
          'SELECT MAX(watch_number) AS latest FROM completion WHERE entry_id = ?',
          variables: [Variable.withString(entryId)],
        )
        .get();
    return rows.single.read<int?>('latest');
  }

  Future<_Facts> _readFacts(String entryId) async {
    final rows = await _record
        .customSelect(
          '''
          SELECT entry.status, entry.episodes_watched, entry.started_at,
            detail.airing_status, detail.episodes, detail.media_type,
            detail.start_date,
            json_extract(detail.json, '\$.broadcast.start_time') AS broadcast,
            json_extract(detail.json, '\$.average_episode_duration') AS seconds
          FROM $entryWithMalDetails
          WHERE entry.entry_id = ?
          ''',
          variables: [Variable.withString(entryId)],
        )
        .get();
    final row = rows.single;
    return _Facts(
      status: EntryStatus.parse(row.read<String>('status')),
      episodesWatched: row.read<int>('episodes_watched'),
      airing: row.read<String?>('airing_status'),
      total: row.read<int?>('episodes'),
      secondsPerEpisode: row.read<int?>('seconds'),
      startedAt: row.read<int?>('started_at'),
      mediaType: row.read<String?>('media_type'),
      startDate: row.read<String?>('start_date'),
      broadcastTime: row.read<String?>('broadcast'),
    );
  }

  int _maxOf(int? total, int watched) =>
      total == null || total < watched ? watched : total;
}

// one watch: a later finish can reuse a watch number, not its date
String _keyWatch(Completion watch) =>
    '${watch.entryId} ${watch.watchNumber} ${watch.completedAt}';

class _Facts {
  const _Facts({
    required this.status,
    required this.episodesWatched,
    this.airing,
    this.total,
    this.secondsPerEpisode,
    this.startedAt,
    this.mediaType,
    this.startDate,
    this.broadcastTime,
  });

  final EntryStatus status;
  final int episodesWatched;
  final String? airing;
  final int? total;
  final int? secondsPerEpisode;
  final int? startedAt;
  final String? mediaType;
  final String? startDate;
  final String? broadcastTime;

  int? countAired(DateTime now) => countAiredEpisodes(
    airingStatus: airing,
    mediaType: mediaType,
    startDate: startDate,
    broadcastTime: broadcastTime,
    total: total,
    now: now,
  );
}
