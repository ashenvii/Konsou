import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/daily_copy.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/net/log.dart';

import '../support/detail_rows.dart';

void main() {
  late Directory folder;
  late Databases databases;
  final separator = Platform.pathSeparator;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_daily_copy');
    databases = await openDatabases(folder);
    await openLog(folder);
  });

  tearDown(() async {
    await closeLog();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  Future<List<String>> closeAndReadLog() async {
    await closeLog();
    return File('${folder.path}${separator}logs${separator}latest.log')
        .readAsLinesSync();
  }

  test('a folder that cannot be written is one log line, and the record '
      'still works', () async {
    // a file where the folder should go refuses every write under it
    File('${folder.path}${separator}copies').writeAsStringSync('');
    await startDailyCopy(folder, DateTime(2026, 12, 9));
    await addEntry(databases, 'a');
    expect(
      await databases.record.select(databases.record.entry).get(),
      hasLength(1),
    );
    final lines = await closeAndReadLog();
    expect(lines.single, matches(RegExp(r'data daily copy failed: file \d+$')));
  });

  test('a record that cannot be read is one log line', () async {
    final empty = Directory('${folder.path}${separator}empty')..createSync();
    await startDailyCopy(empty, DateTime(2026, 12, 9));
    final lines = await closeAndReadLog();
    expect(
      lines.single,
      matches(RegExp(r'data daily copy failed: sqlite \d+$')),
    );
    expect(File('${empty.path}${separator}konsou.db').existsSync(), isFalse);
  });

  test('a copy that works writes no log line', () async {
    await startDailyCopy(folder, DateTime(2026, 12, 9));
    expect(
      File('${folder.path}${separator}copies${separator}konsou-2026-12-09.db')
          .existsSync(),
      isTrue,
    );
    expect(await closeAndReadLog(), isEmpty);
  });
}
