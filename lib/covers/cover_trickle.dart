import 'package:drift/drift.dart';

import '../data/databases.dart';
import '../mal/request_gate.dart';
import '../net/drain_queue.dart';
import 'cover_size.dart';
import 'cover_store.dart';

/// Keeps the medium cover of every entry on the list, fetched in the
/// background once its details are in. Newest change first, so what the user
/// is working on comes before the old shelf. Covers kept before their shape
/// was looked at come last.
class CoverTrickle {
  CoverTrickle({required this.databases, required this.store, this.onProgress});

  final Databases databases;
  final CoverStore store;

  /// Runs after each cover is tried.
  final void Function()? onProgress;
  var _stopped = false;

  /// True when the last run skipped a cover it could not get.
  var leftBehind = false;

  /// Runs until every entry has its cover, or [stop] is called, then trims the
  /// pool.
  Future<void> run() async {
    _stopped = false;
    await store.forgetMissingFiles();
    // asked once a run, but nothing to come back for
    final gone = <int>{};
    final run = await drainQueue<int>(
      tag: 'covers',
      isStopped: () => _stopped,
      next: (skip) async {
        final left = {...skip, ...gone};
        return await _nextTitle(left) ?? await _nextUnchecked(left);
      },
      // a failure or a title with no picture is left alone for this run
      work: (malId) async {
        final outcome = await store.fetchCover(
          malId,
          CoverSize.medium,
          lane: Lane.trickle,
        );
        if (outcome == CoverOutcome.gone) {
          gone.add(malId);
          return false;
        }
        return outcome == CoverOutcome.failed || outcome == CoverOutcome.none;
      },
      onItem: onProgress,
    );
    leftBehind = run.leftBehind;
    await store.trimPool();
  }

  void stop() => _stopped = true;

  Future<int?> _nextTitle(Set<int> skip) async {
    final rows = await databases.record.customSelect('''
      SELECT reference.provider_id
      FROM entry
      JOIN $malReferenceJoin
      JOIN $malDetailJoin
      LEFT JOIN $malCoverJoin
      WHERE detail.cover_medium_url IS NOT NULL
        AND detail.cover_medium_url <> ''
        AND cover.provider_id IS NULL
        AND reference.provider_id NOT IN (${skip.join(', ')})
      GROUP BY reference.provider_id
      ORDER BY MAX(entry.updated_at) DESC, reference.provider_id
      LIMIT 1
      ''').get();
    return rows.isEmpty ? null : rows.single.read<int>('provider_id');
  }

  Future<int?> _nextUnchecked(Set<int> skip) async {
    final cover = databases.details.cover;
    final row =
        await (databases.details.select(cover)
              ..where(
                (row) =>
                    row.provider.equals('mal') &
                    row.size.equals(CoverSize.medium.name) &
                    row.isChecked.not() &
                    row.providerId.isNotIn(skip),
              )
              ..limit(1))
            .getSingleOrNull();
    return row?.providerId;
  }
}
