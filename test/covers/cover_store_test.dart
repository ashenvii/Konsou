import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/details_database.dart';
import 'package:konsou/mal/request_gate.dart';

import '../support/blank_png.dart';
import '../support/detail_rows.dart';

const _mediumUrl = 'https://cdn.myanimelist.net/images/anime/1/10.webp';
const _largeUrl = 'https://cdn.myanimelist.net/images/anime/1/10l.webp';

String _json({String medium = _mediumUrl, String large = _largeUrl}) =>
    '{"title": "T", "main_picture": {"medium": "$medium", "large": "$large"}}';

void main() {
  late Directory folder;
  late Databases databases;
  late List<String> asked;
  late int answer;
  late Map<String, List<int>> files;
  late Set<String> failing;
  var now = DateTime.utc(2026, 11, 9, 12);

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_covers_test');
    databases = await openDatabases(folder);
    asked = [];
    answer = 200;
    files = {};
    failing = {};
    now = DateTime.utc(2026, 11, 9, 12);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  CoverStore buildStore({
    int poolLimit = 1000,
    bool throws = false,
    void Function(int malId)? onSaved,
  }) {
    final client = MockClient((request) async {
      asked.add(request.url.toString());
      if (throws) throw http.ClientException('offline');
      if (failing.contains('${request.url}')) return http.Response('', 500);
      final bytes =
          files[request.url.toString()] ??
          List.filled(100, request.url.path.length);
      return http.Response.bytes(
        bytes,
        answer,
        headers: {'content-type': 'image/webp'},
      );
    });
    return CoverStore(
      databases: databases,
      folder: Directory('${folder.path}/covers'),
      client: client,
      gate: RequestGate(wait: (_) async {}),
      poolLimit: poolLimit,
      onSaved: onSaved,
      now: () => now,
    );
  }

  test('the pool holds 150 MB by default', () {
    expect(defaultPoolLimit, 150 * 1024 * 1024);
  });

  group('size', () {
    test('medium while the drawn picture fits its 225 pixels', () {
      expect(chooseCoverSize(drawnWidth: 100, pixelRatio: 2), CoverSize.medium);
      expect(chooseCoverSize(drawnWidth: 225, pixelRatio: 1), CoverSize.medium);
    });

    test('large once more pixels are needed', () {
      expect(chooseCoverSize(drawnWidth: 120, pixelRatio: 2), CoverSize.large);
      expect(chooseCoverSize(drawnWidth: 300, pixelRatio: 1), CoverSize.large);
    });
  });

  group('clear', () {
    test('the size counts covers and pictures, and clear takes both', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      expect(await store.readSize(), 0);
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      final cover = (await store.readCover(10, CoverSize.medium))!;
      expect(await store.readSize(), 100);

      await store.clear();
      expect(await store.readSize(), 0);
      expect(cover.existsSync(), isFalse);
      expect(await store.readCover(10, CoverSize.medium), isNull);

      // and it can be fetched again
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      expect(await store.readSize(), 100);
    });
  });

  group('fetch', () {
    test('saves the file by MAL id and size, and a row for it', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      final outcome = await store.fetchCover(
        10,
        CoverSize.medium,
        lane: Lane.screen,
      );
      expect(outcome, CoverOutcome.fetched);
      expect(asked, [_mediumUrl]);
      final file = await store.readCover(10, CoverSize.medium);
      expect(file, isNotNull);
      expect(
        file!.path.replaceAll(r'\', '/'),
        endsWith('covers/10-medium-10.webp'),
      );
      expect(file.lengthSync(), 100);
      final row = await databases.details
          .select(databases.details.cover)
          .getSingle();
      expect((row.url, row.bytes, row.size), (_mediumUrl, 100, 'medium'));
    });

    test(
      'tells who is listening when a file is saved, and only then',
      () async {
        await addDetail(databases, 10, _json());
        final saved = <int>[];
        final store = buildStore(onSaved: saved.add);
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
        expect(saved, [10]);
        // the same link again is already kept: nothing new was saved
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
        expect(saved, [10]);
      },
    );

    test('large comes from the large link', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      await store.fetchCover(10, CoverSize.large, lane: Lane.screen);
      expect(asked, [_largeUrl]);
      expect(
        (await store.readCover(10, CoverSize.large))!.path,
        endsWith('10-large-10l.webp'),
      );
    });

    test(
      'a cover already kept from the same link is not fetched again',
      () async {
        await addDetail(databases, 10, _json());
        final store = buildStore();
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
        final outcome = await store.fetchCover(
          10,
          CoverSize.medium,
          lane: Lane.screen,
        );
        expect(outcome, CoverOutcome.current);
        expect(asked, hasLength(1));
      },
    );

    test('a changed link downloads again and removes the old file', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      // the same picture as another file type is not a new one
      final asJpg = _mediumUrl.replaceFirst('.webp', '.jpg');
      await addDetail(databases, 10, _json(medium: asJpg));
      expect(
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.current,
      );
      await addDetail(
        databases,
        10,
        _json(medium: 'https://cdn.myanimelist.net/images/anime/2/20.jpg'),
      );
      final outcome = await store.fetchCover(
        10,
        CoverSize.medium,
        lane: Lane.screen,
      );
      expect(outcome, CoverOutcome.fetched);
      final files = Directory('${folder.path}/covers').listSync();
      expect(files.map((file) => file.path.split(RegExp(r'[\\/]')).last), [
        '10-medium-20.jpg',
      ]);
    });

    group('where the picture is a wide still', () {
      setUp(() async {
        await addDetail(databases, 10, _json());
        files = {
          _mediumUrl: await blankPng(225, 127),
          _largeUrl: await blankPng(600, 338),
        };
      });

      Future<Cover> readRow() =>
          databases.details.select(databases.details.cover).getSingle();

      test('medium keeps the large file, asked for once', () async {
        final store = buildStore();
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
        expect(asked, [_mediumUrl, _largeUrl]);
        final file = await store.readCover(10, CoverSize.medium);
        expect(file!.readAsBytesSync(), files[_largeUrl]);
        expect((await readRow()).isChecked, isTrue);

        expect(
          await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
          CoverOutcome.current,
        );
        expect(asked, hasLength(2));
      });

      test('a cover of a usual shape stays medium', () async {
        files[_mediumUrl] = await blankPng(225, 318);
        await buildStore().fetchCover(10, CoverSize.medium, lane: Lane.screen);
        expect(asked, [_mediumUrl]);
        expect((await readRow()).isChecked, isTrue);
      });

      test('the low one stays while the large one cannot be had, and the next '
          'fetch gets it under a new name', () async {
        final largeFile = files[_largeUrl]!;
        failing = {_largeUrl};
        final store = buildStore();
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
        final low = await store.readCover(10, CoverSize.medium);
        expect(low!.readAsBytesSync(), files[_mediumUrl]);
        expect(
          await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
          CoverOutcome.failed,
        );
        expect(low.existsSync(), isTrue);

        // a new store, since the gate of this one waits after a failure
        failing = {};
        expect(
          await buildStore().fetchCover(
            10,
            CoverSize.medium,
            lane: Lane.screen,
          ),
          CoverOutcome.fetched,
        );
        final tall = await store.readCover(10, CoverSize.medium);
        expect(tall!.readAsBytesSync(), largeFile);
        expect(tall.path, isNot(low.path));
        expect(low.existsSync(), isFalse);
      });
    });

    test('a file deleted from disk is fetched again', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      (await store.readCover(10, CoverSize.medium))!.deleteSync();
      final outcome = await store.fetchCover(
        10,
        CoverSize.medium,
        lane: Lane.screen,
      );
      expect(outcome, CoverOutcome.fetched);
      expect(asked, hasLength(2));
    });

    test('no details, or no picture in them, is none', () async {
      final store = buildStore();
      expect(
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.none,
      );
      await addDetail(databases, 10, '{"title": "T"}');
      expect(
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.none,
      );
      expect(asked, isEmpty);
    });

    test('an error answer or no connection fails and keeps nothing', () async {
      await addDetail(databases, 10, _json());
      answer = 500;
      expect(
        await buildStore().fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.failed,
      );
      expect(
        await buildStore(throws: true)
            .fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.failed,
      );
      expect(
        await databases.details.select(databases.details.cover).get(),
        isEmpty,
      );
    });

    test('a picture MAL no longer has is gone, not failed', () async {
      await addDetail(databases, 10, _json());
      answer = 404;
      expect(
        await buildStore().fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.gone,
      );
    });

    test('an answer that is not an image fails', () async {
      await addDetail(databases, 10, _json());
      final store = CoverStore(
        databases: databases,
        folder: Directory('${folder.path}/covers'),
        client: MockClient(
          (_) async => http.Response(
            '<html>',
            200,
            headers: {'content-type': 'text/html'},
          ),
        ),
        gate: RequestGate(wait: (_) async {}),
        now: () => now,
      );
      expect(
        await store.fetchCover(10, CoverSize.medium, lane: Lane.screen),
        CoverOutcome.failed,
      );
    });
  });

  group('read', () {
    test('nothing kept is null', () async {
      expect(await buildStore().readCover(10, CoverSize.medium), isNull);
    });

    test('a row whose file is gone is dropped', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      (await store.readCover(10, CoverSize.medium))!.deleteSync();
      expect(await store.readCover(10, CoverSize.medium), isNull);
      expect(
        await databases.details.select(databases.details.cover).get(),
        isEmpty,
      );
    });

    test('showing a cover notes when', () async {
      await addDetail(databases, 10, _json());
      final store = buildStore();
      await store.fetchCover(10, CoverSize.medium, lane: Lane.screen);
      now = now.add(const Duration(days: 1));
      await store.readCover(10, CoverSize.medium);
      final row = await databases.details
          .select(databases.details.cover)
          .getSingle();
      expect(row.shownAt, now.millisecondsSinceEpoch);
    });
  });

  group('pool', () {
    Future<void> keep(
      CoverStore store,
      int malId,
      CoverSize size,
      int day,
    ) async {
      await addDetail(databases, malId, _json());
      await store.fetchCover(malId, size, lane: Lane.screen);
      final details = databases.details;
      await (details.update(details.cover)..where(
            (row) => row.providerId.equals(malId) & row.size.equals(size.name),
          ))
          .write(
            CoverCompanion(
              shownAt: Value(
                DateTime.utc(2026, 11, day).millisecondsSinceEpoch,
              ),
            ),
          );
    }

    Future<List<String>> kept() async => [
      for (final row
          in await databases.details.select(databases.details.cover).get())
        '${row.providerId}-${row.size}',
    ]..sort();

    test('over the limit, the least recently shown go first', () async {
      final store = buildStore(poolLimit: 250);
      await keep(store, 1, CoverSize.large, 1);
      await keep(store, 2, CoverSize.large, 3);
      await keep(store, 3, CoverSize.large, 2);
      await store.trimPool();
      expect(await kept(), ['2-large', '3-large']);
      expect(Directory('${folder.path}/covers').listSync(), hasLength(2));
    });

    test('a kept cover noted as shown outlives one shown before it', () async {
      final store = buildStore(poolLimit: 150);
      await keep(store, 1, CoverSize.large, 1);
      await keep(store, 2, CoverSize.large, 2);
      store.noteShown(1, CoverSize.large);
      await store.trimPool();
      expect(await kept(), ['1-large']);
    });

    test('the notes of what was shown are saved on their own too', () async {
      final store = buildStore();
      await keep(store, 1, CoverSize.large, 1);
      await keep(store, 2, CoverSize.large, 1);
      store.noteShown(2, CoverSize.large);
      await store.saveShown();
      final rows = await databases.details
          .select(databases.details.cover)
          .get();
      expect(
        {for (final row in rows) row.providerId: row.shownAt},
        {
          1: DateTime.utc(2026, 11, 1).millisecondsSinceEpoch,
          2: now.millisecondsSinceEpoch,
        },
      );
    });

    test('tells what it dropped, once for all of it', () async {
      final store = buildStore(poolLimit: 100);
      final dropped = <Set<(int, CoverSize)>>[];
      store.dropped.listen(dropped.add);
      await keep(store, 1, CoverSize.large, 1);
      await keep(store, 2, CoverSize.large, 2);
      await keep(store, 3, CoverSize.large, 3);
      await store.trimPool();
      await pumpEventQueue();
      expect(dropped, [
        {(1, CoverSize.large), (2, CoverSize.large)},
      ]);
      (await store.keptFile(3, CoverSize.large))!.deleteSync();
      await store.forgetMissingFiles();
      await pumpEventQueue();
      expect(dropped.last, {(3, CoverSize.large)});
    });

    test('with the folder gone every cover is forgotten', () async {
      final store = buildStore(poolLimit: 100);
      await keep(store, 1, CoverSize.large, 1);
      store.folder.deleteSync(recursive: true);
      await store.forgetMissingFiles();
      expect(await kept(), isEmpty);
    });

    test('the medium cover of a library entry is never dropped', () async {
      final store = buildStore(poolLimit: 0);
      await addEntry(databases, 'a', malId: 1);
      await keep(store, 1, CoverSize.medium, 1);
      await keep(store, 2, CoverSize.medium, 2);
      await keep(store, 1, CoverSize.large, 3);
      await store.trimPool();
      expect(await kept(), ['1-medium']);
    });

    test('a removed entry is in the pool again', () async {
      final store = buildStore(poolLimit: 0);
      await addEntry(databases, 'a', malId: 1);
      await keep(store, 1, CoverSize.medium, 1);
      await store.trimPool();
      expect(await kept(), ['1-medium']);
      final record = databases.record;
      await record.delete(record.entry).go();
      await store.trimPool();
      expect(await kept(), isEmpty);
    });

    test('under the limit, nothing goes', () async {
      final store = buildStore(poolLimit: 1000);
      await keep(store, 1, CoverSize.large, 1);
      await keep(store, 2, CoverSize.medium, 2);
      await store.trimPool();
      expect(await kept(), ['1-large', '2-medium']);
    });
  });

  group('pictures', () {
    String pictureUrl(int number) =>
        'https://cdn.myanimelist.net/images/anime/1/picture$number.jpg';

    Future<List<String>> keptTitles() async {
      final pictures = Directory('${folder.path}/covers/pictures');
      return [
        for (final title in pictures.listSync())
          title.uri.pathSegments.where((part) => part.isNotEmpty).last,
      ]..sort();
    }

    test('a picture is named by its link, the same every run', () async {
      final store = buildStore();
      final first = await store.pictureFile(1, pictureUrl(1));
      final again = await buildStore().pictureFile(1, pictureUrl(1));
      expect(again!.path, first!.path);
      expect(
        first.uri.pathSegments.last,
        matches(RegExp(r'^[0-9a-f]{40}\.jpg$')),
      );
      expect(asked, hasLength(1));
    });

    test(
      'the titles seen longest ago go, a picture seen again stays',
      () async {
        final store = buildStore();
        for (var malId = 1; malId <= CoverStore.keptPictureTitles; malId++) {
          now = now.add(const Duration(minutes: 1));
          await store.pictureFile(malId, pictureUrl(malId));
        }
        now = now.add(const Duration(minutes: 1));
        await store.pictureFile(1, pictureUrl(1));
        now = now.add(const Duration(minutes: 1));
        await store.pictureFile(7, pictureUrl(7));
        expect(await keptTitles(), ['1', '3', '4', '5', '6', '7']);
      },
    );

    test('pictures saved at the same time trim without failing', () async {
      final store = buildStore();
      await Future.wait([
        for (var malId = 1; malId <= 10; malId++)
          store.pictureFile(malId, pictureUrl(malId)),
      ]);
      expect(await keptTitles(), hasLength(CoverStore.keptPictureTitles));
    });
  });
}
