import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/saved_list.dart';

import '../support/temp_databases.dart';

void main() {
  final now = DateTime(2026, 12, 27, 9);
  late Databases databases;

  setUp(() async => databases = await openTempDatabases());

  Future<SavedList?> read(String name) =>
      readSavedList(databases.details, name);

  test('gives back the titles in their order, with when they came', () async {
    await saveList(databases.details, 'all', [
      {'id': 2, 'title': '花'},
      {'id': 1},
    ], now: now);
    final saved = (await read('all'))!;
    expect(saved.titles, [
      {'id': 2, 'title': '花'},
      {'id': 1},
    ]);
    expect(saved.fetchedAt, now);
    expect(await read('movie'), isNull);
  });

  test('a list fetched again takes the place of the one before', () async {
    await saveList(databases.details, 'all', [
      {'id': 1},
    ], now: now);
    final later = now.add(const Duration(days: 1));
    await saveList(databases.details, 'all', [
      {'id': 5},
    ], now: later);
    final saved = (await read('all'))!;
    expect(saved.titles, [
      {'id': 5},
    ]);
    expect(saved.fetchedAt, later);
  });

  test('lists nobody asked for in a month go', () async {
    await saveList(databases.details, 'Fall 2026', [], now: now);
    await saveList(
      databases.details,
      'all',
      [],
      now: now.add(const Duration(days: 29)),
    );
    expect(await read('Fall 2026'), isNotNull);
    await saveList(
      databases.details,
      'all',
      [],
      now: now.add(const Duration(days: 31)),
    );
    expect(await read('Fall 2026'), isNull);
    expect(await read('all'), isNotNull);
  });
}
