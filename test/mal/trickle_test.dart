import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/trickle.dart';

import '../support/temp_databases.dart';
import '../support/detail_rows.dart';
import '../support/test_matching.dart';

final _now = DateTime.utc(2026, 11, 8, 12);

/// A saved row of title 1 with its studios and related titles.
const _savedRow =
    '{"id": 1, "studios": [], "num_list_users": 1, "related_anime": []}';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  Future<void> markGone(int malId, Duration ago) {
    return addGonePage(
      databases,
      malId,
      checkedAt: _now.subtract(ago).millisecondsSinceEpoch,
    );
  }

  /// A trickle whose requests answer through [respond], noting each title asked.
  /// Searches answer with no results, so matching asks nothing for a detail.
  Trickle trickleAnswering(
    List<int> asked,
    http.Response Function(int malId) respond,
  ) {
    final client = MockClient((request) async {
      if (request.url.pathSegments.last == 'anime') {
        return http.Response('{"data": []}', 200);
      }
      final malId = int.parse(request.url.pathSegments.last);
      asked.add(malId);
      return respond(malId);
    });
    final matching = buildMatching(databases, client, now: () => _now);
    return Trickle(
      record: databases.record,
      detailRequest: matching.detailRequest,
      matching: matching,
      now: () => _now,
    );
  }

  test('fetches in the agreed order and skips what it should', () async {
    await addEntry(databases, 'watching', malId: 1, changedAt: 100);
    await addEntry(
      databases,
      'completed',
      malId: 2,
      status: 'completed',
      changedAt: 300,
    );
    await addEntry(
      databases,
      'planned',
      malId: 3,
      status: 'plan_to_watch',
      changedAt: 200,
    );
    await addEntry(
      databases,
      'rewatching',
      malId: 4,
      status: 'rewatching',
      changedAt: 400,
    );
    await addEntry(
      databases,
      'has details',
      malId: 5,
      status: 'completed',
      changedAt: 500,
    );
    await addEntry(
      databases,
      'gone lately',
      malId: 6,
      status: 'dropped',
      changedAt: 600,
    );
    await addEntry(
      databases,
      'gone long ago',
      malId: 7,
      status: 'dropped',
      changedAt: 700,
    );
    await addEntry(
      databases,
      'on hold',
      malId: 8,
      status: 'on_hold',
      changedAt: 50,
    );
    await addEntry(databases, 'no mal page', changedAt: 900);
    await addEntry(
      databases,
      'refused',
      malId: 9,
      status: 'plan_to_watch',
      changedAt: 150,
    );
    final details = databases.details;
    await addDetail(
      databases,
      5,
      '{"id": 5, "num_scoring_users": 0, "related_anime": []}',
    );
    await markGone(6, const Duration(days: 10));
    await markGone(7, const Duration(days: 31));

    final asked = <int>[];
    await trickleAnswering(
      asked,
      (malId) => malId == 9
          ? http.Response('', 403)
          : http.Response(
              '{"id": $malId, "num_scoring_users": 0, "studios": [], "num_list_users": 1}',
              200,
            ),
    ).run();

    // watching and rewatching share the first tier, most recently changed
    // first; then the saved title from before studios were asked for
    expect(asked, [4, 1, 3, 9, 8, 2, 7, 5]);
    final saved = await details.select(details.detail).get();
    expect(saved.map((row) => row.providerId).toSet(), {1, 2, 3, 4, 5, 7, 8});
    expect(
      saved.where((row) => row.providerId != 5).every((row) => !row.isFull),
      isTrue,
    );
  });

  test('stops when asked', () async {
    for (var i = 1; i <= 3; i++) {
      await addEntry(databases, 'entry $i', malId: i, changedAt: i);
    }
    final asked = <int>[];
    late final Trickle trickle;
    trickle = trickleAnswering(asked, (_) {
      trickle.stop();
      return http.Response('{}', 200);
    });

    await trickle.run();

    expect(asked, hasLength(1));
  });

  test('matches not-linked entries once details are filled', () async {
    await addEntry(databases, 'linked', malId: 1);
    await addEntry(databases, 'not linked', changedAt: 2);
    final asked = <int>[];

    await trickleAnswering(
      asked,
      (malId) => http.Response(
        '{"id": $malId, "num_scoring_users": 0, "studios": [], "num_list_users": 1}',
        200,
      ),
    ).run();

    expect(asked, [1]);
    final details = databases.details;
    final attempts = await details.select(details.matchAttempt).get();
    expect(attempts.single.entryId, 'not linked');
  });

  test(
    'leaves a saved title that was never asked for its score to the screen',
    () async {
      await addEntry(
        databases,
        'old row',
        malId: 1,
        status: 'completed',
        json: _savedRow,
      );
      final asked = <int>[];

      await trickleAnswering(
        asked,
        (malId) => http.Response(
          '{"id": $malId, "mean": 8.5, "num_scoring_users": 10}',
          200,
        ),
      ).run();

      expect(asked, isEmpty);
    },
  );

  test('fetches again, once, titles saved before the filters read all '
      'they do, after matching', () async {
    await addEntry(databases, 'old', malId: 1, status: 'completed');
    await addEntry(databases, 'new', malId: 2, changedAt: 2);
    await addEntry(databases, 'no list users', malId: 3, status: 'dropped');
    await addEntry(databases, 'not linked', changedAt: 3);
    final details = databases.details;
    for (final (id, json) in [
      (1, '{"id": 1, "num_scoring_users": 0, "related_anime": []}'),
      (
        2,
        '{"id": 2, "num_scoring_users": 0, "studios": [], "num_list_users": 1, "related_anime": []}',
      ),
      (3, '{"id": 3, "studios": [], "related_anime": []}'),
    ]) {
      await addDetail(databases, id, json);
    }
    final asked = <int>[];

    // MAL leaving studios out again must not loop
    await trickleAnswering(
      asked,
      (malId) => http.Response(
        '{"id": $malId, "num_scoring_users": 0, "related_anime": []}',
        200,
      ),
    ).run();

    expect(asked, [1, 3]);
    final attempts = await details.select(details.matchAttempt).get();
    expect(attempts.single.entryId, 'not linked');
  });

  test('fetches a list title that only a search saved, once a run even if '
      'MAL sends no related titles, and leaves a title off the list', () async {
    await addEntry(databases, 'found by search', malId: 1);
    await addDetail(
      databases,
      1,
      '{"id": 1, "title": "From a search", "studios": [], "num_list_users": 1}',
    );
    await addDetail(
      databases,
      77,
      '{"id": 77, "title": "Only searched", "studios": [], "num_list_users": 1}',
    );
    final asked = <int>[];

    await trickleAnswering(
      asked,
      (malId) => http.Response(
        '{"id": $malId, "studios": [], "num_list_users": 1}',
        200,
      ),
    ).run();

    expect(asked, [1]);
  });

  test(
    'a title whose row has its related titles is not fetched again',
    () async {
      await addEntry(databases, 'complete', malId: 1, json: _savedRow);
      final asked = <int>[];

      await trickleAnswering(
        asked,
        (malId) => http.Response('{"id": $malId, "related_anime": []}', 200),
      ).run();

      expect(asked, isEmpty);
    },
  );
}
