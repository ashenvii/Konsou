import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/record_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
    'a version 1 record takes the new alert type and keeps its alerts',
    () async {
      final folder = Directory.systemTemp.createTempSync('konsou_upgrade');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}${Platform.pathSeparator}konsou.db');
      sqlite3.open(file.path)
        ..execute(
          '''
        CREATE TABLE alert (
          entry_id TEXT NOT NULL,
          related_provider TEXT NOT NULL CHECK (related_provider IN ('mal', 'anilist')),
          related_provider_id INTEGER NOT NULL,
          type TEXT NOT NULL CHECK (type IN (
            'sequel', 'side_story', 'spin_off', 'movie', 'started_airing')),
          seen BOOLEAN NOT NULL DEFAULT FALSE,
          dismissed BOOLEAN NOT NULL DEFAULT FALSE,
          created_at INTEGER NOT NULL,
          PRIMARY KEY (entry_id, related_provider, related_provider_id, type))''',
        )
        ..execute("INSERT INTO alert VALUES ('a', 'mal', 7, 'sequel', 0, 0, 1)")
        ..execute('CREATE TABLE entry (entry_id TEXT PRIMARY KEY, status TEXT)')
        ..execute('PRAGMA user_version = 1')
        ..close();

      final record = RecordDatabase(NativeDatabase(file));
      addTearDown(record.close);
      await record.customStatement(
        "INSERT INTO alert VALUES ('a', 'mal', 8, 'earlier_unmarked', 0, 0, 2)",
      );
      expect(await record.select(record.alert).get(), hasLength(2));
    },
  );

  test('a version 2 record gains the tables for taken-back rows', () async {
    final folder = Directory.systemTemp.createTempSync('konsou_upgrade');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}${Platform.pathSeparator}konsou.db');
    sqlite3.open(file.path)
      ..execute('CREATE TABLE setting ("key" TEXT PRIMARY KEY, value TEXT)')
      ..execute('CREATE TABLE entry (entry_id TEXT PRIMARY KEY, status TEXT)')
      ..execute('PRAGMA user_version = 2')
      ..close();

    final record = RecordDatabase(NativeDatabase(file));
    addTearDown(record.close);
    expect(await record.select(record.completionRemoval).get(), isEmpty);
    expect(await record.select(record.alertRemoval).get(), isEmpty);
  });

  test('a version 3 record turns Not interested into Dropped', () async {
    final folder = Directory.systemTemp.createTempSync('konsou_upgrade');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}${Platform.pathSeparator}konsou.db');
    sqlite3.open(file.path)
      ..execute('CREATE TABLE entry (entry_id TEXT PRIMARY KEY, status TEXT)')
      ..execute("INSERT INTO entry VALUES ('a', 'not_interested')")
      ..execute("INSERT INTO entry VALUES ('b', 'watching')")
      ..execute('PRAGMA user_version = 3')
      ..close();

    final record = RecordDatabase(NativeDatabase(file));
    addTearDown(record.close);
    final rows = await record
        .customSelect('SELECT status FROM entry ORDER BY entry_id')
        .get();
    expect(rows.map((row) => row.data['status']), ['dropped', 'watching']);
  });
}
