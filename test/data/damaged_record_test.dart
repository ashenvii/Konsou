import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/damaged_record.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/detail_rows.dart';

void main() {
  late Directory folder;
  final separator = Platform.pathSeparator;
  final now = DateTime(2026, 12, 25, 18, 4, 9);
  final garbage = Uint8List.fromList(List.filled(9000, 7));

  setUp(() => folder = Directory.systemTemp.createTempSync('konsou_damaged'));
  tearDown(() => folder.deleteSync(recursive: true));

  File at(String name) => File('${folder.path}$separator$name');
  final names = {
    'record': recordDatabaseName,
    'damaged': 'konsou-damaged-2026-12-25-180409.db',
  };
  File record() => at(names['record']!);
  File damaged() => at(names['damaged']!);
  File copy(String name) => at('copies${separator}konsou-$name.db');

  // a list of [ids], closed again
  Future<void> writeList(List<String> ids) async {
    final databases = await openDatabases(folder);
    for (final id in ids) {
      await addEntry(databases, id);
    }
    await databases.close();
  }

  Future<List<String>> readList() async {
    final databases = await openDatabases(folder);
    final entries = await databases.record.select(databases.record.entry).get();
    await databases.close();
    return [for (final entry in entries) entry.entryId]..sort();
  }

  test('a sound list and a first start are left alone', () async {
    expect(restoreDamagedRecord(folder, now), isNull);
    expect(record().existsSync(), isFalse);
    await writeList(['a']);
    await saveDailyCopy(folder, now);
    await writeList(['b']);
    expect(restoreDamagedRecord(folder, now), isNull);
    expect(await readList(), ['a', 'b']);
    expect(damaged().existsSync(), isFalse);
  });

  test('the newest copy takes the place of a damaged list, which is '
      'kept', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, DateTime(2026, 12, 24));
    await writeList(['b']);
    await saveDailyCopy(folder, now);
    record().writeAsBytesSync(garbage);

    expect(restoreDamagedRecord(folder, now), (
      savedAt: DateTime(2026, 12, 25),
    ));
    expect(await readList(), ['a', 'b']);
    expect(damaged().readAsBytesSync(), garbage);
    // the copy itself is still there, and nothing is left half done
    expect(copy('2026-12-25').existsSync(), isTrue);
    expect(at('konsou-waiting.db').existsSync(), isFalse);
    expect(restoreDamagedRecord(folder, now), isNull);
  });

  test('damage in the middle of the file is found', () async {
    await writeList([for (var i = 0; i < 2000; i++) 'title-$i']);
    await saveDailyCopy(folder, now);
    final bytes = record().readAsBytesSync();
    final middle = bytes.length ~/ 2 ~/ 4096 * 4096;
    bytes.fillRange(middle, middle + 4096, 0xFF);
    record().writeAsBytesSync(bytes);
    expect(restoreDamagedRecord(folder, now)?.savedAt, DateTime(2026, 12, 25));
    expect(await readList(), hasLength(2000));
  });

  test('a copy that is damaged too is passed over', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, DateTime(2026, 12, 24));
    copy('2026-12-25').writeAsBytesSync(garbage);
    record().writeAsBytesSync(garbage);
    expect(restoreDamagedRecord(folder, now)?.savedAt, DateTime(2026, 12, 24));
    expect(await readList(), ['a']);
  });

  test('a copy from before a large change counts by its time, one from a '
      'wrong clock comes last', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, now);
    await saveDailyCopy(folder, DateTime(2027, 3));
    await writeList(['b']);
    await saveExtraCopy(folder, DateTime(2026, 12, 25, 9), ListChange.add);
    record().writeAsBytesSync(garbage);
    expect(
      restoreDamagedRecord(folder, now)?.savedAt,
      DateTime(2026, 12, 25, 9),
    );
    expect(await readList(), ['a', 'b']);
  });

  test('a file a power cut left empty is a damaged one', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, now);
    record().writeAsBytesSync([]);
    expect(restoreDamagedRecord(folder, now), isNotNull);
    expect(await readList(), ['a']);
  });

  test('with no copy to read the list starts empty, and the damaged file is '
      'kept', () async {
    record().writeAsBytesSync(garbage);
    expect(restoreDamagedRecord(folder, now), (savedAt: null));
    expect(await readList(), isEmpty);
    expect(damaged().readAsBytesSync(), garbage);
  });

  test('a repair cut off half way is finished at the next start', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, now);
    record().renameSync(damaged().path);
    copy('2026-12-25').copySync(at('konsou-waiting.db').path);
    expect(restoreDamagedRecord(folder, now), isNotNull);
    expect(await readList(), ['a']);
  });

  test('a list open elsewhere is left alone', () async {
    await writeList(['a']);
    await saveDailyCopy(folder, now);
    final holder = sqlite3.open(record().path)
      ..execute('PRAGMA locking_mode = EXCLUSIVE')
      ..execute('BEGIN EXCLUSIVE');
    addTearDown(holder.close);
    expect(restoreDamagedRecord(folder, now), isNull);
    expect(record().existsSync(), isTrue);
  });
}
