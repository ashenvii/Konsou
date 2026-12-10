import '../data/record_database.dart';
import '../net/drain_queue.dart';
import 'detail_request.dart';
import 'matching.dart';
import 'request_gate.dart';

/// The order the trickle works through entries: Watching and Rewatching
/// first, then Planned, On hold, Completed, Dropped, Not interested, most
/// recently changed first within each.
const trickleOrder = '''
  CASE entry.status
    WHEN 'watching' THEN 0 WHEN 'rewatching' THEN 0
    WHEN 'plan_to_watch' THEN 1 WHEN 'on_hold' THEN 2
    WHEN 'completed' THEN 3 WHEN 'dropped' THEN 4 ELSE 5
  END, entry.updated_at DESC''';

// saved, but from before the short field list asked for studios
const _savedBeforeStudios =
    "detail.provider_id IS NOT NULL AND json_type(detail.json, '\$.studios') IS NULL";

/// Fetches details in the background, one title at a time, for entries that
/// have none yet or only a search row's, which has no related titles, then
/// matches not-linked entries, then fetches again the
/// saved titles from before genres and studios were asked for, which the
/// Library's filters need. It keeps no progress of its own: what is still
/// missing is what is left. Any other newer field is not its work:
/// `ScoreFill` asks for it when it is on screen.
class Trickle {
  Trickle({
    required this.record,
    required this.detailRequest,
    required this.matching,
    this.onProgress,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RecordDatabase record;
  final DetailRequest detailRequest;
  final Matching matching;

  /// Runs after each title is tried, whether or not its details came.
  final void Function()? onProgress;
  final DateTime Function() _now;
  var _stopped = false;

  /// True when the last run skipped a title that failed (offline, say).
  var leftBehind = false;

  /// Runs until every entry has details and every due match is tried, or
  /// [stop] is called.
  Future<void> run() async {
    _stopped = false;
    final missing = await _drain(backfill: false);
    leftBehind = missing.leftBehind;
    if (!missing.finished) return;
    await matching.run();
    if (_stopped) return;
    final backfill = await _drain(backfill: true);
    leftBehind = missing.leftBehind || backfill.leftBehind;
  }

  Future<({bool finished, bool leftBehind})> _drain({required bool backfill}) {
    // a title comes once a run, even if MAL still sent no studios or no
    // related titles
    final tried = <int>{};
    return drainQueue<int>(
      tag: backfill ? 'trickle backfill' : 'trickle',
      isStopped: () => _stopped,
      next: (skip) async {
        final malId = await _nextTitle({...skip, ...tried}, backfill: backfill);
        if (malId != null) tried.add(malId);
        return malId;
      },
      work: (malId) async => (await detailRequest.fetch(
        malId,
        lane: Lane.trickle,
        full: false,
      )).didFail,
      onItem: onProgress,
    );
  }

  void stop() {
    _stopped = true;
    matching.stop();
  }

  Future<int?> _nextTitle(Set<int> skip, {required bool backfill}) async {
    final passOver = {...skip, ...await readGonePages(record, _now())};
    final rows = await record.customSelect('''
      SELECT entry_reference.provider_id
      FROM entry
      JOIN entry_reference ON entry_reference.entry_id = entry.entry_id
        AND entry_reference.provider = 'mal'
      LEFT JOIN details.detail ON detail.provider = 'mal'
        AND detail.provider_id = entry_reference.provider_id
      WHERE ${backfill ? _savedBeforeStudios : 'NOT COALESCE(detail.has_relations, 0)'}
        AND entry_reference.provider_id NOT IN (${passOver.join(', ')})
      ORDER BY $trickleOrder
      LIMIT 1
      ''').get();
    return rows.isEmpty ? null : rows.single.read<int>('provider_id');
  }
}
