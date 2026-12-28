import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/covers/cover_trickle.dart';
import 'package:konsou/data/databases.dart';
// the table class shares the name
import 'package:konsou/data/details_database.dart';
import 'package:konsou/mal/request_gate.dart';

import '../support/blank_png.dart';
import '../support/detail_rows.dart';
import '../support/detail_rows.dart' as rows;

String _url(int malId, [String ext = 'webp']) =>
    'https://cdn.myanimelist.net/images/anime/1/$malId.$ext';

String _json(int malId, [String ext = 'webp']) =>
    '{"main_picture": {"medium": "${_url(malId, ext)}", '
    '"large": "${_largeUrl(malId, ext)}"}}';

String _largeUrl(int malId, [String ext = 'webp']) =>
    'https://cdn.myanimelist.net/images/anime/1/${malId}l.$ext';

void main() {
  late Directory folder;
  late Databases databases;
  late List<String> asked;
  late Set<int> failing;
  late Set<int> dead;
  late Map<String, List<int>> files;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_cover_trickle');
    databases = await openDatabases(folder);
    asked = [];
    failing = {};
    dead = {};
    files = {};
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  CoverStore buildStore({
    int poolLimit = defaultPoolLimit,
    void Function()? onRequest,
  }) => CoverStore(
    databases: databases,
    folder: Directory('${folder.path}/covers'),
    client: MockClient((request) async {
      asked.add(request.url.toString());
      onRequest?.call();
      final malId = int.parse(
        RegExp(r'/(\d+)').firstMatch(request.url.path)!.group(1)!,
      );
      if (failing.contains(malId)) return http.Response('', 500);
      if (dead.contains(malId)) return http.Response('', 404);
      return http.Response.bytes(
        files[request.url.toString()] ?? [1, 2, 3],
        200,
        headers: {'content-type': 'image/webp'},
      );
    }),
    gate: RequestGate(wait: (_) async {}),
    poolLimit: poolLimit,
  );

  Future<void> addEntry(
    String id,
    int malId, {
    required int changedAt,
    bool withDetails = true,
  }) async {
    await rows.addEntry(databases, id, malId: malId, changedAt: changedAt);
    if (withDetails) await addDetail(databases, malId, _json(malId));
  }

  test('fetches the medium cover of each entry, newest change first', () async {
    await addEntry('old', 1, changedAt: 10);
    await addEntry('new', 2, changedAt: 20);
    await CoverTrickle(databases: databases, store: buildStore()).run();
    expect(asked, [_url(2), _url(1)]);
  });

  test('skips entries with no details and covers already kept', () async {
    await addEntry('a', 1, changedAt: 10);
    await addEntry('b', 2, changedAt: 20, withDetails: false);
    final store = buildStore();
    await store.fetchCover(1, CoverSize.medium, lane: Lane.screen);
    asked.clear();
    await CoverTrickle(databases: databases, store: store).run();
    expect(asked, isEmpty);
  });

  test('fetches again when the picture link changed', () async {
    await addEntry('a', 1, changedAt: 10);
    final store = buildStore();
    await CoverTrickle(databases: databases, store: store).run();
    await addDetail(databases, 1, _json(1, 'jpg'));
    asked.clear();
    await CoverTrickle(databases: databases, store: store).run();
    expect(asked, isEmpty, reason: 'the same picture as another file type');
    await addDetail(databases, 1, _json(100));
    await CoverTrickle(databases: databases, store: store).run();
    expect(asked, [_url(100)]);
  });

  test('covers kept before their shape was looked at are looked at once, and '
      'only a wide still is fetched, on the list or not', () async {
    await addEntry('a', 1, changedAt: 10);
    await addEntry('b', 2, changedAt: 20);
    await addDetail(databases, 3, _json(3));
    files = {
      for (final malId in [1, 2, 3])
        _url(malId): await blankPng(225, malId == 2 ? 318 : 127),
    };
    final store = buildStore();
    final cover = databases.details.cover;
    // as an older Konsou left them
    for (final malId in [1, 2, 3]) {
      final name = '$malId-medium.webp';
      File('${folder.path}/covers/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(files[_url(malId)]!);
      await databases.details
          .into(cover)
          .insert(
            CoverCompanion.insert(
              provider: 'mal',
              providerId: malId,
              size: 'medium',
              url: _url(malId),
              fileName: name,
              bytes: 1,
              fetchedAt: 1,
              shownAt: 1,
            ),
          );
    }
    final trickle = CoverTrickle(databases: databases, store: store);
    await trickle.run();
    expect(asked, unorderedEquals([_largeUrl(1), _largeUrl(3)]));
    expect(trickle.leftBehind, isFalse);
    final rows = await databases.details.select(cover).get();
    expect(rows.every((row) => row.isChecked), isTrue);

    asked.clear();
    await trickle.run();
    expect(asked, isEmpty);
  });

  test('a cover whose file was deleted is fetched again', () async {
    await addEntry('a', 1, changedAt: 10);
    final store = buildStore();
    await CoverTrickle(databases: databases, store: store).run();
    (await store.readCover(1, CoverSize.medium))!.deleteSync();
    asked.clear();
    await CoverTrickle(databases: databases, store: store).run();
    expect(asked, [_url(1)]);
  });

  test('a failed cover does not hold up the rest or repeat', () async {
    await addEntry('a', 1, changedAt: 20);
    await addEntry('b', 2, changedAt: 10);
    failing = {1};
    await CoverTrickle(databases: databases, store: buildStore()).run();
    expect(asked, [_url(1), _url(2)]);
  });

  test('a dead address is asked once and leaves nothing behind', () async {
    await addEntry('a', 1, changedAt: 20);
    await addEntry('b', 2, changedAt: 10);
    dead = {1};
    final trickle = CoverTrickle(databases: databases, store: buildStore());
    await trickle.run();
    expect(asked, [_url(1), _url(2)]);
    expect(trickle.leftBehind, isFalse);

    failing = {1};
    await trickle.run();
    expect(trickle.leftBehind, isTrue);
  });

  test('stop ends the run', () async {
    await addEntry('a', 1, changedAt: 20);
    await addEntry('b', 2, changedAt: 10);
    late CoverTrickle trickle;
    final store = buildStore(onRequest: () => trickle.stop());
    trickle = CoverTrickle(databases: databases, store: store);
    await trickle.run();
    expect(asked, hasLength(1));
  });

  test('trims the pool when it is done', () async {
    await addEntry('a', 1, changedAt: 10);
    await addDetail(databases, 9, _json(9));
    final store = buildStore(poolLimit: 0);
    await store.fetchCover(9, CoverSize.medium, lane: Lane.screen);
    await CoverTrickle(databases: databases, store: store).run();
    final kept = await databases.details.select(databases.details.cover).get();
    expect(kept.map((row) => row.providerId), [1]);
  });
}
