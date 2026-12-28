import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/backup/delete_library.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/sync/drive_client.dart';
import 'package:konsou/sync/drive_sync.dart';
import 'package:konsou/sync/google_sign_in.dart';
import 'package:konsou/sync/local_record.dart';

import '../support/fake_google.dart';
import '../support/sync_rows.dart';

final _now = DateTime.utc(2026, 12, 27, 12);
final _all = [for (var id = 1; id <= 141; id++) id];

void main() {
  late Directory folder;
  late Databases databases;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_old_list_test');
    databases = await openDatabases(folder);
  });
  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  group('titles removed here that old Konsou still has', () {
    late FakeGoogle google;
    late DriveSync sync;

    setUp(() async {
      google = FakeGoogle()..addFile(oldListFileName, writeOldList(_all));
      final signIn = GoogleSignIn(
        clientId: 'client',
        clientSecret: 'secret',
        client: google.client,
        store: MemoryTokenStore()..tokens = buildTokens(google),
        openBrowser: (_) async {},
      );
      sync = DriveSync(
        record: databases.record,
        drive: DriveClient(
          client: google.client,
          accessToken: signIn.accessToken,
        ),
        signIn: signIn,
        now: () => _now,
        startTimer: (_, _) => Timer(const Duration(days: 1), () {}),
      );
      await sync.run();
    });
    tearDown(() => sync.dispose());

    Future<List<Object?>> readIds() async => [
      for (final entry in (await readLocalRecord(databases.record)).entries)
        entry['entry_id'],
    ];

    void writeAgain() => google.file(oldListFileName)!
      ..content = writeOldList(_all)
      ..version += 1;

    Future<void> removeAll() async {
      await removeEverywhere(databases.record, _now);
      await sync.run();
      writeAgain();
    }

    test('are counted, stay out by themselves, and come back', () async {
      await removeAll();
      expect((await sync.compareLists()).removed, _all.length);
      await sync.join();
      expect(await readIds(), isEmpty);

      expect((await sync.compareLists(bringBack: true)).onDrive, _all.length);
      await sync.keepJoin(bringBack: true);
      await sync.join();
      expect(await readIds(), hasLength(_all.length));
      // for good: the removals are gone from Drive too
      expect((await sync.compareLists()).removed, 0);
      writeAgain();
      await sync.run();
      expect(await readIds(), hasLength(_all.length));
    });

    test("come back with Drive's list in place of this one", () async {
      await removeAll();
      await sync.keepJoin(takeDrives: true, bringBack: true);
      await sync.join();
      expect(await readIds(), hasLength(_all.length));
    });

    test('can be removed again after that', () async {
      await removeAll();
      await sync.keepJoin(bringBack: true);
      await sync.join();
      await removeAll();
      await sync.run();
      expect(await readIds(), isEmpty);
    });

    test('are not asked about when they are only a few', () async {
      await EntryEdits(
        databases: databases,
        now: () => _now,
      ).remove(['legacy-1']);
      await sync.run();
      writeAgain();
      expect((await sync.compareLists()).removed, 0);
    });
  });
}
