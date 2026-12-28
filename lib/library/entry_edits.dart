import 'dart:math' show max;

import 'package:drift/drift.dart';

import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/generate_id.dart';
import '../data/record_database.dart';
import 'aired_episodes.dart';
import 'earlier_titles.dart';
import 'entry_copies.dart';
import 'entry_status.dart';

/// Whether an edit went through, and why not.
enum EditResult { done, notAiredYet, stillAiring, notWatching, notCompleted }

/// Puts an edit back.
class UndoEdit {
  const UndoEdit(this.run);

  final Future<void> Function() run;
}

/// What an earlier-titles mark did: how many titles it changed, and what they
/// were before.
class EarlierMark {
  const EarlierMark(this.before, this.applied, this.added, this.saved);

  /// Every title's entry before the mark, null for the ones it made.
  final EntryCopies before;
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

/// What an edit does to an entry: the count and status it ends at, and
/// whether it goes through.
typedef EditPlan = ({int episodes, EntryStatus status, EditResult result});

/// [facts] as they are, with [result] as the answer.
EditPlan _unchanged(EntryFacts facts, EditResult result) =>
    (episodes: facts.episodes, status: facts.status, result: result);

/// What setting the episode count to [count] does to an entry with [facts]:
/// the count and status it ends at, and whether it goes through. Nothing
/// changes when the count stays or the edit is refused. The count is held to
/// the total, and reaching it finishes the title. Before the first episode is
/// out nothing can be watched; after it the count of episodes out is only a
/// guess, since a series can open with several in one night, so it holds
/// nobody back.
EditPlan planEpisodes(EntryFacts facts, int count) {
  if (!facts.status.isWatching) {
    return _unchanged(facts, EditResult.notWatching);
  }
  final total = facts.total;
  final episodes = count < 0
      ? 0
      : total != null && count > total
      ? total
      : count;
  if (episodes == facts.episodes) return _unchanged(facts, EditResult.done);
  if (facts.aired == 0 && episodes > facts.episodes) {
    return _unchanged(facts, EditResult.notAiredYet);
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
EditPlan planStatus(EntryFacts facts, EntryStatus target) {
  if (facts.status == target) return _unchanged(facts, EditResult.done);
  if (target == EntryStatus.rewatching &&
      facts.status == EntryStatus.completed) {
    return (episodes: 0, status: target, result: EditResult.done);
  }
  final locked = findAiringLock(facts.airing, target);
  if (locked != null) return _unchanged(facts, locked);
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

  Future<EditResult> setStatus(String entryId, EntryStatus target) =>
      _editFrom(entryId, (facts) => _decideStatus(entryId, facts, target));

  _Decision _decideStatus(String entryId, _Facts facts, EntryStatus target) {
    final plan = planStatus(_episodeFacts(facts), target);
    if (plan.status == facts.status) return (plan.result, null);
    return (
      plan.result,
      (time) async {
        await _savePlan(
          entryId,
          time,
          facts,
          plan,
          startedAt: target == EntryStatus.watching ? _firstStart(facts) : null,
        );
        if (facts.status == EntryStatus.completed &&
            target != EntryStatus.rewatching) {
          await _takeBackLastCompletion(entryId, time);
        }
      },
    );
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
  /// completes it; one before the first broadcast is refused.
  Future<EditResult> setEpisodes(String entryId, int count) =>
      _editFrom(entryId, (facts) {
        final plan = planEpisodes(_episodeFacts(facts), count);
        if (plan.episodes == facts.episodesWatched) return (plan.result, null);
        return (
          plan.result,
          (time) => _savePlan(
            entryId,
            time,
            facts,
            plan,
            startedAt: _firstStart(facts),
          ),
        );
      });

  // what [plan] comes to, with a finish in the history
  Future<void> _savePlan(
    String entryId,
    int time,
    _Facts facts,
    EditPlan plan, {
    int? startedAt,
  }) async {
    await _writeProgress(
      entryId,
      time,
      status: plan.status,
      episodes: plan.episodes,
      startedAt: startedAt,
    );
    if (plan.status == EntryStatus.completed) {
      await _logCompletion(entryId, facts, plan.episodes);
    }
  }

  /// What an edit's rules read of the entry, as it is saved now.
  Future<EntryFacts> readFacts(String entryId) async =>
      _episodeFacts(await _readFacts(entryId));

  EntryFacts _episodeFacts(_Facts facts) => (
    status: facts.status,
    episodes: facts.episodesWatched,
    total: facts.total,
    aired: facts.schedule.countAired(_now()),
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

  Future<EditResult> rewatch(String entryId) => _editFrom(
    entryId,
    (facts) => facts.status == EntryStatus.completed
        ? _decideStatus(entryId, facts, EntryStatus.rewatching)
        : (EditResult.notCompleted, null),
  );

  Future<void> remove(List<String> entryIds) async {
    if (entryIds.isEmpty) return;
    await _edit((time) async {
      for (final id in entryIds) {
        await _removeEntry(id, time);
      }
    });
  }

  // what a removal takes with the entry and a whole copy keeps
  static const _besideTables = [
    'entry_reference',
    'match_decline',
    'alert',
    'details.match_suggestion',
    'details.match_attempt',
    'details.franchise_link',
  ];

  Future<void> _removeEntry(String entryId, int time) async {
    for (final table in [
      'completion',
      'completion_removal',
      'alert_removal',
      ..._besideTables,
    ]) {
      await _record.customUpdate(
        'DELETE FROM $table WHERE entry_id = ?',
        variables: [Variable.withString(entryId)],
        updates: {},
      );
    }
    await (_record.delete(
      _record.entry,
    )..where((row) => row.entryId.equals(entryId))).go();
    await _record
        .into(_record.deletion)
        .insertOnConflictUpdate(
          DeletionCompanion.insert(entryId: entryId, deletedAt: time),
        );
  }

  /// The entries as they are now, null for one not on the list. A [whole]
  /// copy can bring its entry back after a removal.
  Future<EntryCopies> copyEntries(
    List<String> entryIds, {
    bool whole = false,
  }) async {
    final entries = await (_record.select(
      _record.entry,
    )..where((row) => row.entryId.isIn(entryIds))).get();
    final watches = await (_record.select(
      _record.completion,
    )..where((row) => row.entryId.isIn(entryIds))).get();
    final copies = <String, EntryCopy?>{for (final id in entryIds) id: null};
    for (final entry in entries) {
      copies[entry.entryId] = EntryCopy(
        entry,
        [
          for (final watch in watches)
            if (watch.entryId == entry.entryId) watch,
        ],
        beside: whole
            ? {
                for (final table in _besideTables)
                  table: [
                    for (final row
                        in await _record
                            .customSelect(
                              'SELECT * FROM $table WHERE entry_id = ?',
                              variables: [Variable.withString(entry.entryId)],
                            )
                            .get())
                      row.data,
                  ],
              }
            : null,
        sameTitle: whole ? await _readSameTitle(entry.entryId) : const {},
      );
    }
    return copies;
  }

  /// Puts entries that are as in [from] back to what they are in [to]: only
  /// the parts the two differ in, so a change made to anything else since is
  /// kept. An entry whose own parts changed since is left alone.
  Future<PutBack> putBack(EntryCopies from, EntryCopies to) async {
    final saved = <({Entry entry, int? malId})>[];
    final removed = <String>[];
    final renamed = <String, String>{};
    await _edit((time) async {
      final now = await copyEntries([...from.keys]);
      for (final entryId in findChangedEntries(from, to)) {
        final was = from[entryId];
        final target = to[entryId];
        final current = now[entryId];
        if (target == null) {
          if (current == null || findChangedParts(current, was!).isNotEmpty) {
            continue;
          }
          await _removeEntry(entryId, time);
          removed.add(entryId);
          continue;
        }
        var id = entryId;
        if (was == null) {
          if (current != null || await _isAddedAgain(target, renamed)) continue;
          id = await _bringBack(target, time);
          renamed[entryId] = id;
        } else {
          final parts = findChangedParts(was, target);
          if (current == null ||
              findChangedParts(current, was).any(parts.contains)) {
            continue;
          }
          await _writeParts(target, parts, time);
          await _matchWatches(current, target, time);
        }
        saved.add((
          entry: (await _readEntry(id))!,
          malId: await _findMalId(id),
        ));
      }
    });
    return PutBack(saved: saved, removed: removed, renamed: renamed);
  }

  Future<void> _writeParts(EntryCopy target, Set<EntryPart> parts, int time) {
    final entry = target.entry;
    Value<T> only<T>(EntryPart part, T value) =>
        parts.contains(part) ? Value(value) : const Value.absent();
    Value<int> timed(Set<EntryPart> group) =>
        group.any(parts.contains) ? Value(time) : const Value.absent();
    return _writeEntry(
      entry.entryId,
      EntryCompanion(
        status: only(EntryPart.status, entry.status),
        episodesWatched: only(EntryPart.episodes, entry.episodesWatched),
        startedAt: only(EntryPart.startDate, entry.startedAt),
        score: only(EntryPart.score, entry.score),
        notes: only(EntryPart.notes, entry.notes),
        progressChangedAt: timed({
          EntryPart.status,
          EntryPart.episodes,
          EntryPart.startDate,
        }),
        scoreChangedAt: timed({EntryPart.score}),
        notesChangedAt: timed({EntryPart.notes}),
      ),
    );
  }

  // the finished watches [target] has, by number: the rest are taken back
  Future<void> _matchWatches(
    EntryCopy current,
    EntryCopy target,
    int time,
  ) async {
    final wanted = {for (final watch in target.watches) watch.watchNumber};
    final present = {for (final watch in current.watches) watch.watchNumber};
    for (final watch in current.watches) {
      if (!wanted.contains(watch.watchNumber)) await _removeWatch(watch, time);
    }
    for (final watch in target.watches) {
      if (!present.contains(watch.watchNumber)) await _returnWatch(watch);
    }
  }

  Future<void> _returnWatch(Completion watch) async {
    final marks = _record.completionRemoval;
    Expression<bool> isMarkOf(Completion watch) =>
        marks.entryId.equals(watch.entryId) &
        marks.watchNumber.equals(watch.watchNumber) &
        marks.completedAt.equals(watch.completedAt);
    var returned = watch;
    if ((await readDevice(_record)).lastSyncedAt == null) {
      await (_record.delete(marks)..where((_) => isMarkOf(watch))).go();
    } else {
      // the mark may have synced, and then it wins on every merge: the watch
      // comes back as another one, a thousandth of a second later
      while ((await (_record.select(
        marks,
      )..where((_) => isMarkOf(returned))).get()).isNotEmpty) {
        returned = returned.copyWith(completedAt: returned.completedAt + 1);
      }
    }
    await _record.into(_record.completion).insert(returned);
  }

  // every entry linked to the MAL title [entryId] is linked to
  Future<Set<String>> _readSameTitle(String entryId) async => {
    for (final row
        in await _record
            .customSelect(
              '''
              SELECT other.entry_id FROM entry_reference own
              JOIN entry_reference other
                ON other.provider = own.provider
                AND other.provider_id = own.provider_id
              WHERE own.entry_id = ? AND own.provider = 'mal'
              ''',
              variables: [Variable.withString(entryId)],
            )
            .get())
      row.read<String>('entry_id'),
  };

  // whether the title was added again since [copy] was made. Another entry
  // of it that was there all along does not count, nor one [renamed] just now
  Future<bool> _isAddedAgain(
    EntryCopy copy,
    Map<String, String> renamed,
  ) async {
    for (final row in copy.beside!['entry_reference']!) {
      if (row['provider'] != 'mal') continue;
      final now =
          await (_record.select(_record.entryReference)..where(
                (other) =>
                    other.provider.equals('mal') &
                    other.providerId.equals(row['provider_id']! as int),
              ))
              .get();
      final known = {...copy.sameTitle, ...renamed.values};
      if (now.any((other) => !known.contains(other.entryId))) return true;
    }
    return false;
  }

  // under a new id: the old one's removal mark is final on every device
  Future<String> _bringBack(EntryCopy copy, int time) async {
    final id = generateId();
    await _record
        .into(_record.entry)
        .insert(
          copy.entry
              .toCompanion(true)
              .copyWith(entryId: Value(id), progressChangedAt: Value(time)),
        );
    for (final watch in copy.watches) {
      await _record
          .into(_record.completion)
          .insert(watch.copyWith(entryId: id));
    }
    for (final MapEntry(key: table, value: rows) in copy.beside!.entries) {
      for (final row in rows) {
        final values = {...row, 'entry_id': id};
        await _record.customInsert(
          'INSERT INTO $table (${values.keys.join(', ')}) '
          'VALUES (${values.keys.map((_) => '?').join(', ')})',
          variables: [for (final value in values.values) Variable(value)],
          updates: {if (table == 'entry_reference') _record.entryReference},
        );
      }
    }
    return id;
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

  // an edit that goes by what the entry holds now. Read in the same
  // transaction it writes in, so a sync cannot change it in between
  Future<EditResult> _editFrom(
    String entryId,
    _Decision Function(_Facts facts) decide,
  ) async {
    final (result, wrote) = await _record.transaction(() async {
      final (result, write) = decide(await _readFacts(entryId));
      await write?.call(await readEditTime(_record, _now()));
      return (result, write != null);
    });
    if (wrote) onChanged?.call();
    return result;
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

  Future<int?> _findMalId(String entryId) async {
    final row =
        await (_record.select(_record.entryReference)..where(
              (row) => row.entryId.equals(entryId) & row.provider.equals('mal'),
            ))
            .getSingleOrNull();
    return row?.providerId;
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
    final before = await copyEntries([
      for (final entryId in known.values) ?entryId,
    ]);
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
      {...before, for (final entryId in created) entryId: null},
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
      for (final alert in await (_record.select(
        _record.alert,
      )..where((_) => _remindersOf(entryId))).get())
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
      () => _edit(
        (time) => _dropAlerts(
          _remindersOf(entryId) & _record.alert.relatedProviderId.isIn(added),
          time,
        ),
      ),
    );
  }

  Expression<bool> _remindersOf(String entryId) =>
      _record.alert.entryId.equals(entryId) &
      _record.alert.type.equals('earlier_unmarked');

  /// Drops every reminder of earlier titles kept for [entryId]; the undo
  /// brings them back.
  Future<UndoEdit> dropEarlierReminders(String entryId) async {
    final dropped = await (_record.select(
      _record.alert,
    )..where((_) => _remindersOf(entryId))).get();
    await _edit((time) => _dropAlerts(_remindersOf(entryId), time));
    return UndoEdit(
      () => _edit((_) async {
        for (final alert in dropped) {
          // later than the one dropped, whose mark would take it away again
          final createdAt = max(
            _now().millisecondsSinceEpoch,
            alert.createdAt + 1,
          );
          await _record
              .into(_record.alert)
              .insertOnConflictUpdate(alert.copyWith(createdAt: createdAt));
        }
      }),
    );
  }

  // leaves a mark for each, so sync does not bring them back
  Future<void> _dropAlerts(Expression<bool> which, int time) async {
    for (final alert in await (_record.select(
      _record.alert,
    )..where((_) => which)).get()) {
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
    await (_record.delete(_record.alert)..where((_) => which)).go();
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
            json_extract(detail.json, '\$.broadcast.day_of_the_week') AS day,
            json_extract(detail.json, '\$.broadcast.start_time') AS time,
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
      schedule: AiringSchedule(
        airingStatus: row.read<String?>('airing_status'),
        mediaType: row.read<String?>('media_type'),
        startDate: row.read<String?>('start_date'),
        total: row.read<int?>('episodes'),
        broadcastDay: row.read<String?>('day'),
        broadcastTime: row.read<String?>('time'),
      ),
    );
  }

  int _maxOf(int? total, int watched) =>
      total == null || total < watched ? watched : total;
}

// the answer to an edit, and what it writes, null when that is nothing
typedef _Decision = (EditResult, Future<void> Function(int time)?);

class _Facts {
  const _Facts({
    required this.status,
    required this.episodesWatched,
    required this.schedule,
    this.airing,
    this.total,
    this.secondsPerEpisode,
    this.startedAt,
  });

  final EntryStatus status;
  final int episodesWatched;
  final String? airing;
  final int? total;
  final int? secondsPerEpisode;
  final int? startedAt;
  final AiringSchedule schedule;
}
