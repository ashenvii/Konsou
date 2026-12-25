import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/add_old_list.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/import/old_migrations.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

/// An old Konsou's database as 0.7.0 leaves it, with two made-up titles still
/// in the side file.
({File file, raw.Database open}) _writeOldList(Directory folder) {
  final file = File('${folder.path}/konsou.db');
  final db = raw.sqlite3.open(file.path)
    ..execute('PRAGMA journal_mode = WAL')
    ..execute(
      'CREATE TABLE _sqlx_migrations (version BIGINT PRIMARY KEY, '
      'success BOOLEAN NOT NULL)',
    );
  for (var version = 1; version <= 9; version++) {
    final sql = oldMigrations[version];
    if (sql != null) db.execute(sql);
    db.execute('INSERT INTO _sqlx_migrations VALUES (?, 1)', [version]);
  }
  for (final (id, name) in [(11, 'Alpha'), (12, 'Bravo')]) {
    db.execute(
      'INSERT INTO anime_list (anilist_id, title_romaji, status, '
      'episodes_watched, added_at, updated_at) VALUES (?, ?, ?, 3, ?, ?)',
      [id, name, 'watching', 1700000000000, 1700000000000],
    );
  }
  return (file: file, open: db);
}

class _DamagedStore extends InMemorySharedPreferencesStore {
  _DamagedStore() : super.empty();

  @override
  Future<Map<String, Object>> getAllWithParameters(
    GetAllParameters parameters,
  ) async => throw const FormatException('Unexpected end of input');
}

void main() {
  late Databases databases;
  late Directory folder;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    databases = await openTempDatabases();
    folder = Directory.systemTemp.createTempSync('konsou_old_list');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  Future<int> count() async {
    final row = await databases.record
        .customSelect('SELECT count(*) FROM entry')
        .getSingle();
    return row.read<int>('count(*)');
  }

  test('the first start brings the old list over, and only reads it', () async {
    final old = _writeOldList(folder);
    final before = old.file.readAsBytesSync();
    expect(await addOldList(databases, old.file), formatOldListAdded(2));
    expect(await count(), 2);
    expect(old.file.readAsBytesSync(), before);
    old.open.close();
  });

  test('a library emptied later stays empty', () async {
    final old = _writeOldList(folder)..open.close();
    await addOldList(databases, old.file);
    await databases.record.customStatement('DELETE FROM entry');
    expect(await addOldList(databases, old.file), isNull);
    expect(await count(), 0);
  });

  test('a library that holds something is left, then and later', () async {
    final old = _writeOldList(folder)..open.close();
    await addEntry(databases, 'mine');
    expect(await addOldList(databases, old.file), isNull);
    expect(await count(), 1);
    await databases.record.customStatement('DELETE FROM entry');
    expect(await addOldList(databases, old.file), isNull);
    expect(await count(), 0);
  });

  test('without an old list nothing is said', () async {
    expect(await addOldList(databases, null), isNull);
  });

  test('after a failure it joins what was added since', () async {
    final missing = File('${folder.path}/gone/konsou.db');
    await addOldList(databases, missing);
    await addEntry(databases, 'mine');
    final old = _writeOldList(folder)..open.close();
    expect(await addOldList(databases, old.file), formatOldListAdded(2));
    expect(await count(), 3);
    expect(await addOldList(databases, old.file), isNull);
  });

  test(
    'damaged preferences leave the list for later and say nothing',
    () async {
      final old = _writeOldList(folder)..open.close();
      SharedPreferencesStorePlatform.instance = _DamagedStore();
      expect(await addOldList(databases, old.file), isNull);
      expect(await count(), 0);
      SharedPreferences.setMockInitialValues({});
      expect(await addOldList(databases, old.file), formatOldListAdded(2));
    },
  );

  test('a failure says so and is tried again at the next start', () async {
    final missing = File('${folder.path}/gone/konsou.db');
    expect(await addOldList(databases, missing), oldListFailedToast);
    final old = _writeOldList(folder)..open.close();
    expect(await addOldList(databases, old.file), formatOldListAdded(2));
  });
}
