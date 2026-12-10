import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/detail_request.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/mal/search_request.dart';
import 'package:konsou/search/title_words.dart';

void main() {
  final asked = <Uri>[];
  late Directory folder;
  late Databases databases;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_search_test');
    databases = await openDatabases(folder);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  SearchRequest searchAnswering(http.Response Function() respond) {
    asked.clear();
    return SearchRequest(
      clientId: 'test-client',
      client: MockClient((request) async {
        asked.add(request.url);
        expect(request.headers['X-MAL-CLIENT-ID'], 'test-client');
        return respond();
      }),
      gate: RequestGate(wait: (_) async {}),
      details: databases.details,
      now: () => DateTime.utc(2026, 12, 10),
    );
  }

  http.Response readSample(String name) => http.Response.bytes(
    File('test/mal/samples/$name.json').readAsBytesSync(),
    200,
  );

  test('reads the titles MAL found, in its order', () async {
    final results = await searchAnswering(() => readSample('search_frieren'))
        .search('Sousou no Frieren', lane: Lane.screen);

    expect(results!.first['id'], 52991);
    expect(readProviderTitles(results.first), contains('Sousou no Frieren'));
    expect(asked.single.queryParameters['q'], 'Sousou no Frieren');
    expect(asked.single.queryParameters['fields'], listFields);
  });

  test('asks for adult titles too', () async {
    await searchAnswering(() => readSample('search_frieren'))
        .search('Bible Black', lane: Lane.screen);

    expect(asked.single.queryParameters['nsfw'], 'true');
  });

  test('the list fields carry the score and ask for no related titles', () {
    final fields = listFields.split(',');
    expect(fields, contains('mean'));
    // MAL ignores these in a list; asked for, they would clear a saved row's
    const ignored = [
      'related_anime',
      'related_manga',
      'recommendations',
      'statistics',
      'pictures',
      'background',
      'videos',
      'opening_themes',
      'ending_themes',
    ];
    for (final field in ignored) {
      expect(listFields, isNot(contains(field)));
    }
    for (final field in fields) {
      expect(fullDetailFields.split(','), contains(field));
    }
  });

  test('every title found is saved, and found again is one row', () async {
    final search = searchAnswering(() => readSample('search_frieren'));
    await search.search('Frieren', lane: Lane.screen);
    await search.search('Frieren', lane: Lane.screen);

    final details = databases.details;
    final rows = await details.select(details.detail).get();
    expect(rows.map((row) => row.providerId), contains(52991));
    expect(rows.length, 4);
    final frieren = rows.firstWhere((row) => row.providerId == 52991);
    expect(frieren.title, 'Sousou no Frieren');
    expect(frieren.isFull, isFalse);
    expect(frieren.hasRelations, isFalse);
    expect(
      frieren.fetchedAt,
      DateTime.utc(2026, 12, 10).millisecondsSinceEpoch,
    );
  });

  test('a failed or empty search saves nothing', () async {
    await searchAnswering(() => readSample('search_nothing'))
        .search('Scott Pilgrim Takes Off', lane: Lane.trickle);
    await searchAnswering(() => http.Response('', 500))
        .search('Scott Pilgrim', lane: Lane.trickle);

    final details = databases.details;
    expect(await details.select(details.detail).get(), isEmpty);
  });

  test('nothing found is an empty list, a failure is null', () async {
    expect(
      await searchAnswering(() => readSample('search_nothing'))
          .search('Scott Pilgrim Takes Off', lane: Lane.trickle),
      isEmpty,
    );
    expect(
      await searchAnswering(() => http.Response('', 500))
          .search('Scott Pilgrim', lane: Lane.trickle),
      isNull,
    );
  });

  test('a 200 that is not a search answer is a failure', () async {
    for (final body in ['<html>Down</html>', '[]', '{"data":{}}', '{}']) {
      expect(
        await searchAnswering(() => http.Response(body, 200))
            .search('Frieren', lane: Lane.screen),
        isNull,
      );
    }
  });

  test('a short query asks nothing and a long one is cut', () async {
    final search = searchAnswering(() => readSample('search_nothing'));
    expect(await search.search(' ab ', lane: Lane.screen), isEmpty);
    expect(asked, isEmpty);

    await search.search('x' * 70, lane: Lane.screen);
    expect(asked.single.queryParameters['q'], 'x' * maxQueryLength);
  });
}
