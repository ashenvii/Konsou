import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/details_database.dart';
import 'package:sqlite3/sqlite3.dart';

/// The gone page table of the first versions, with one page in it.
const _goneRow = [
  'CREATE TABLE gone_page (provider TEXT NOT NULL, '
      'provider_id INTEGER NOT NULL, checked_at INTEGER NOT NULL, '
      'PRIMARY KEY (provider, provider_id))',
  "INSERT INTO gone_page VALUES ('mal', 7, 1)",
];

/// The detail table before it had columns of its own read from the json.
const _detailTable = '''
  CREATE TABLE detail (
    provider TEXT NOT NULL, provider_id INTEGER NOT NULL,
    fetched_at INTEGER NOT NULL, json TEXT NOT NULL,
    is_full BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (provider, provider_id))''';

/// The cover table from version 2 on, before covers were looked at.
const _coverTable =
    'CREATE TABLE cover (provider TEXT NOT NULL, '
    'provider_id INTEGER NOT NULL, size TEXT NOT NULL, '
    'url TEXT NOT NULL, file_name TEXT NOT NULL, bytes INTEGER NOT NULL, '
    'fetched_at INTEGER NOT NULL, shown_at INTEGER NOT NULL, '
    'PRIMARY KEY (provider, provider_id, size))';

/// A details file as an older Konsou left it: [statements] run on a new
/// file stamped [version], beside its cover table. Its folder goes after the
/// test.
File oldDetailsFile(int version, List<String> statements) {
  final folder = Directory.systemTemp.createTempSync('konsou_upgrade');
  addTearDown(() => folder.deleteSync(recursive: true));
  final file = File('${folder.path}${Platform.pathSeparator}details.db');
  final db = sqlite3.open(file.path);
  if (version > 1) db.execute(_coverTable);
  statements.forEach(db.execute);
  db
    ..execute('PRAGMA user_version = $version')
    ..close();
  return file;
}

/// Opens [file] as today's details database, which upgrades it.
DetailsDatabase openUpgraded(File file) {
  final details = DetailsDatabase(NativeDatabase(file));
  addTearDown(details.close);
  return details;
}

Future<List<String>> tableNames(DetailsDatabase details) async {
  final rows = await details
      .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
      .get();
  return [for (final row in rows) row.read<String>('name')];
}

void main() {
  test(
    'a version 1 details file gets the cover table and keeps its rows',
    () async {
      final file = oldDetailsFile(1, [..._goneRow]);

      final details = openUpgraded(file);
      final tables = await tableNames(details);
      expect(tables, contains('cover'));
      expect(await details.select(details.gonePage).get(), hasLength(1));
    },
  );

  test(
    'a details file stamped version 2 with the old cover_url column gets the '
    'medium and large columns and keeps its rows',
    () async {
      final file = oldDetailsFile(2, [
        '''
          CREATE TABLE detail (
            provider TEXT NOT NULL, provider_id INTEGER NOT NULL,
            fetched_at INTEGER NOT NULL, json TEXT NOT NULL,
            is_full BOOLEAN NOT NULL DEFAULT FALSE,
            cover_url TEXT GENERATED ALWAYS AS (COALESCE(
              json_extract(json, '\$.main_picture.large'),
              json_extract(json, '\$.main_picture.medium'))) VIRTUAL,
            PRIMARY KEY (provider, provider_id))''',
        "INSERT INTO detail (provider, provider_id, fetched_at, json) "
            "VALUES ('mal', 5, 1, "
            '\'{"main_picture":{"medium":"m.jpg","large":"l.jpg"}}\')',
      ]);

      final details = openUpgraded(file);
      final row = await details
          .customSelect(
            'SELECT cover_medium_url AS m, cover_large_url AS l FROM detail',
          )
          .getSingle();
      expect(row.read<String>('m'), 'm.jpg');
      expect(row.read<String>('l'), 'l.jpg');
    },
  );

  test('a version 3 details file gets the MAL score column', () async {
    final file = oldDetailsFile(3, [
      _detailTable,
      "INSERT INTO detail (provider, provider_id, fetched_at, json) "
          "VALUES ('mal', 5, 1, '{\"mean\": 7.5}')",
    ]);

    final details = openUpgraded(file);
    final row = await details
        .customSelect('SELECT mal_score FROM detail')
        .getSingle();
    expect(row.read<double>('mal_score'), 7.5);
  });

  test('a version 4 details file loses the scan quiet streak column and '
      'keeps its schedule', () async {
    final file = oldDetailsFile(4, [
      'CREATE TABLE scan_schedule (provider TEXT NOT NULL, '
          'provider_id INTEGER NOT NULL, last_check_at INTEGER NOT NULL, '
          'next_check_at INTEGER NOT NULL, '
          'quiet_streak INTEGER NOT NULL DEFAULT 0, '
          'PRIMARY KEY (provider, provider_id))',
      "INSERT INTO scan_schedule VALUES ('mal', 9, 1, 2, 3)",
      _detailTable,
    ]);

    final details = openUpgraded(file);
    final row = await details.select(details.scanSchedule).getSingle();
    expect((row.providerId, row.lastCheckAt, row.nextCheckAt), (9, 1, 2));
  });

  test('a version 5 details file gets the has relations column and keeps '
      'its rows', () async {
    final file = oldDetailsFile(5, [
      _detailTable,
      "INSERT INTO detail (provider, provider_id, fetched_at, json) VALUES "
          "('mal', 5, 1, '{\"related_anime\": []}'), "
          "('mal', 6, 1, '{\"title\": \"a search row\"}')",
    ]);

    final details = openUpgraded(file);
    final rows = await details
        .customSelect('SELECT provider_id, has_relations FROM detail')
        .get();
    expect(
      {
        for (final row in rows)
          row.read<int>('provider_id'): row.read<bool>('has_relations'),
      },
      {5: true, 6: false},
    );
  });

  test('a version 6 details file loses the unused search cache table and '
      'keeps its rows', () async {
    final file = oldDetailsFile(6, [
      'CREATE TABLE search_cache (query_hash TEXT NOT NULL PRIMARY KEY, '
          'query_text TEXT NOT NULL, results TEXT NOT NULL, '
          'cached_at INTEGER NOT NULL)',
      ..._goneRow,
    ]);

    final details = openUpgraded(file);
    final tables = await tableNames(details);
    expect(tables, isNot(contains('search_cache')));
    expect(await details.select(details.gonePage).get(), hasLength(1));
  });

  test('a version 8 details file loses the unused cover tone table and keeps '
      'its rows', () async {
    final file = oldDetailsFile(8, [
      'CREATE TABLE cover_tone (provider TEXT NOT NULL, '
          'provider_id INTEGER NOT NULL, url TEXT NOT NULL, tone INTEGER, '
          'PRIMARY KEY (provider, provider_id))',
      ..._goneRow,
    ]);

    final details = openUpgraded(file);
    expect(await tableNames(details), isNot(contains('cover_tone')));
    expect(await details.select(details.gonePage).get(), hasLength(1));
  });

  test('a version 9 details file gets the table for lists from MAL and keeps '
      'its rows', () async {
    final file = oldDetailsFile(9, [..._goneRow]);

    final details = openUpgraded(file);
    expect(await tableNames(details), contains('mal_list'));
    expect(await details.select(details.gonePage).get(), hasLength(1));
  });

  test('a version 10 details file keeps its covers, none looked at', () async {
    final file = oldDetailsFile(10, [
      "INSERT INTO cover VALUES ('mal', 5, 'medium', 'u', 'f', 1, 2, 3)",
    ]);

    final cover = await openUpgraded(file).managers.cover.getSingle();
    expect((cover.fileName, cover.shownAt, cover.isChecked), ('f', 3, false));
  });
}
