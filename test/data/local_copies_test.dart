import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/detail_rows.dart';

void main() {
  late Directory folder;
  late Directory copies;
  late Databases databases;
  final separator = Platform.pathSeparator;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_local_copies');
    copies = Directory('${folder.path}${separator}copies');
    databases = await openDatabases(folder);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  File inCopies(String name) => File('${copies.path}$separator$name');

  List<String> names() =>
      [for (final file in copies.listSync()) file.path.split(separator).last]
        ..sort();

  /// Stands in for an earlier day's copy, or for any other file.
  void leave(String name) => inCopies(name)
    ..createSync(recursive: true)
    ..writeAsStringSync(name);

  List<String> days(int first, int last) => [
    for (var day = first; day <= last; day++)
      'konsou-2026-12-${'$day'.padLeft(2, '0')}.db',
  ];

  List<Object?> readEntryIds(File file) {
    final copy = sqlite3.open(file.path);
    try {
      return [
        for (final row in copy.select('SELECT entry_id FROM entry ORDER BY 1'))
          row['entry_id'],
      ];
    } finally {
      copy.close();
    }
  }

  test('each day gets one copy, named by its date', () async {
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    await saveDailyCopy(folder, DateTime(2026, 12, 10));
    expect(names(), days(9, 10));
  });

  test('a second launch the same day writes nothing', () async {
    await addEntry(databases, 'a');
    await saveDailyCopy(folder, DateTime(2026, 12, 9, 8));
    final copy = inCopies('konsou-2026-12-09.db');
    final before = copy.readAsBytesSync();
    await addEntry(databases, 'b');
    await saveDailyCopy(folder, DateTime(2026, 12, 9, 23, 59));
    expect(names(), days(9, 9));
    expect(copy.readAsBytesSync(), before);
  });

  test('the eighth day removes the oldest copy', () async {
    for (var day = 1; day <= 7; day++) {
      await saveDailyCopy(folder, DateTime(2026, 12, day));
    }
    expect(names(), days(1, 7));
    await saveDailyCopy(folder, DateTime(2026, 12, 8));
    expect(names(), days(2, 8));
  });

  test('files this code did not name are never deleted', () async {
    const strangers = [
      'konsou-2020-01-01 (1).db',
      'konsou-2020-01-01.db.bak',
      'konsou-2020-1-1.db',
      'konsou.db',
      'my-konsou-2020-01-01.db',
      'notes.part',
    ];
    strangers.forEach(leave);
    // a folder with a copy's name
    Directory(inCopies('konsou-2020-01-01.db').path).createSync();
    days(1, 8).forEach(leave);
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    expect(
      names(),
      unorderedEquals([...strangers, 'konsou-2020-01-01.db', ...days(3, 9)]),
    );
  });

  test('copies from updates never push out the others', () async {
    for (var hour = 1; hour <= 3; hour++) {
      await saveExtraCopy(
        folder,
        DateTime(2026, 12, 9, hour),
        ListChange.delete,
      );
    }
    for (var hour = 4; hour <= 8; hour++) {
      await saveExtraCopy(
        folder,
        DateTime(2026, 12, 9, hour),
        ListChange.update,
      );
    }
    await saveExtraCopy(folder, DateTime(2026, 12, 9, 9), ListChange.add);
    expect(names(), [
      'konsou-2026-12-09-020000-delete.db',
      'konsou-2026-12-09-030000-delete.db',
      'konsou-2026-12-09-080000-update.db',
      'konsou-2026-12-09-090000-add.db',
    ]);
  });

  test('a half-written copy from a crash is cleared', () async {
    leave('konsou-2026-12-08.db.part');
    leave('konsou-2026-12-09.db.part');
    await addEntry(databases, 'a');
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    expect(names(), days(9, 9));
    expect(readEntryIds(inCopies('konsou-2026-12-09.db')), ['a']);
  });

  test('a clock set back deletes no copy, and is caught up later', () async {
    days(1, 7).forEach(leave);
    await saveDailyCopy(folder, DateTime(2001));
    expect(names(), ['konsou-2001-01-01.db', ...days(1, 7)]);
    await saveDailyCopy(folder, DateTime(2026, 12, 8));
    expect(names(), days(2, 8));
  });

  test('a copy dated ahead does not take the place of a real one', () async {
    leave('konsou-2099-01-01.db');
    days(1, 7).forEach(leave);
    await saveDailyCopy(folder, DateTime(2026, 12, 8));
    expect(names(), [...days(2, 8), 'konsou-2099-01-01.db']);
  });

  test('a copy that fails half way leaves no part and no gap', () async {
    days(1, 7).forEach(leave);
    // three titles of many pages each, then damage near the end of the file
    for (final id in ['a', 'b', 'c']) {
      await addEntry(databases, id, name: id * 200000);
    }
    await databases.close();
    final live = File('${folder.path}${separator}konsou.db');
    final good = live.readAsBytesSync();
    live.writeAsBytesSync([
      ...good.take(good.length - 4096 * 20),
      ...List.filled(4096 * 20, 0xFF),
    ]);
    await expectLater(
      saveDailyCopy(folder, DateTime(2026, 12, 8)),
      throwsA(isA<SqliteException>()),
    );
    expect(names(), days(1, 7));
    live.writeAsBytesSync(good);
    databases = await openDatabases(folder);
  });

  test('rows still in the wal are in the copy, and the live files stay as '
      'they were', () async {
    await databases.record.customStatement('PRAGMA wal_autocheckpoint = 0');
    await databases.record.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    for (final id in ['a', 'b', 'c']) {
      await addEntry(databases, id, malId: 1, score: 7);
    }
    final live = File('${folder.path}${separator}konsou.db');
    final wal = File('${live.path}-wal');
    expect(wal.lengthSync(), greaterThan(0));
    final before = (live.readAsBytesSync(), wal.readAsBytesSync());

    await saveDailyCopy(folder, DateTime(2026, 12, 9));

    expect(live.readAsBytesSync(), before.$1);
    expect(wal.readAsBytesSync(), before.$2);
    // the copy stands alone in another folder and opens as a normal record
    final elsewhere = Directory('${folder.path}${separator}elsewhere')
      ..createSync();
    inCopies('konsou-2026-12-09.db')
        .copySync('${elsewhere.path}${separator}konsou.db');
    final opened = await openDatabases(elsewhere);
    addTearDown(opened.close);
    expect(
      await opened.record.select(opened.record.entry).get(),
      await databases.record.select(databases.record.entry).get(),
    );
    expect(
      await opened.record.select(opened.record.entryReference).get(),
      hasLength(3),
    );
    await opened.close();
  });

  test('copies are listed newest first with their title counts', () async {
    await addEntry(databases, 'a');
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    await addEntry(databases, 'b');
    await saveExtraCopy(
      folder,
      DateTime(2026, 12, 9, 14, 5, 6),
      ListChange.add,
    );
    await saveDailyCopy(folder, DateTime(2026, 12, 10));
    leave('konsou-2026-12-08.db');
    leave('notes.db');
    final listed = await listLocalCopies(folder);
    expect(
      [for (final copy in listed) (copy.savedAt, copy.isExtra, copy.titles)],
      [
        (DateTime(2026, 12, 10), false, 2),
        (DateTime(2026, 12, 9, 14, 5, 6), true, 2),
        (DateTime(2026, 12, 9), false, 1),
      ],
    );
  });

  test('a copy says what it was saved before; an older one does not', () async {
    await addEntry(databases, 'a');
    final time = DateTime(2026, 12, 9, 14, 5, 6);
    await saveExtraCopy(folder, time, ListChange.restore);
    // the same second again is a copy of its own
    await saveExtraCopy(folder, time, ListChange.delete);
    inCopies('konsou-2026-12-09-140507-delete.db')
        .copySync(inCopies('konsou-2026-12-08-090000.db').path);
    final listed = await listLocalCopies(folder);
    expect(
      [for (final copy in listed) (copy.savedAt, copy.isExtra, copy.before)],
      [
        (DateTime(2026, 12, 9, 14, 5, 7), true, ListChange.delete),
        (time, true, ListChange.restore),
        (DateTime(2026, 12, 8, 9), true, null),
      ],
    );
  });

  test('a copy says what happened since it was saved', () async {
    Future<void> run(String sql) => databases.record.customStatement(sql);
    for (final id in ['gone', 'watched', 'scored', 'noted', 'same']) {
      await addEntry(databases, id);
    }
    await run('UPDATE entry SET episodes_watched = 3');
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    await run("DELETE FROM entry WHERE entry_id = 'gone'");
    await run(
      "UPDATE entry SET episodes_watched = 12, status = 'completed' "
      "WHERE entry_id = 'watched'",
    );
    await run("UPDATE entry SET score = 9 WHERE entry_id = 'scored'");
    await run("UPDATE entry SET notes = 'x' WHERE entry_id = 'noted'");
    await addEntry(databases, 'new');
    await saveDailyCopy(folder, DateTime(2026, 12, 10));
    final [today, yesterday] = await listLocalCopies(folder);
    expect(today.since, (added: 0, removed: 0, watched: 0, changed: 0));
    expect(yesterday.since, (added: 1, removed: 1, watched: 9, changed: 2));
  });

  test('copies are still listed when the record cannot be read', () async {
    await addEntry(databases, 'a');
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    await databases.close();
    final live = File('${folder.path}${separator}konsou.db');
    final good = live.readAsBytesSync();
    live.writeAsStringSync('no database' * 1000);
    final copy = (await listLocalCopies(folder)).single;
    expect((copy.titles, copy.since), (1, null));
    live.writeAsBytesSync(good);
    databases = await openDatabases(folder);
  });

  test('the newest three extra copies stay and never push out a day', () async {
    await saveDailyCopy(folder, DateTime(2026, 12, 9));
    for (var hour = 10; hour < 15; hour++) {
      await saveExtraCopy(
        folder,
        DateTime(2026, 12, 9, hour),
        ListChange.delete,
      );
    }
    expect(names(), [
      'konsou-2026-12-09-120000-delete.db',
      'konsou-2026-12-09-130000-delete.db',
      'konsou-2026-12-09-140000-delete.db',
      'konsou-2026-12-09.db',
    ]);
  });

  test('a list with no copies yet is empty', () async {
    expect(await listLocalCopies(folder), isEmpty);
  });
}
