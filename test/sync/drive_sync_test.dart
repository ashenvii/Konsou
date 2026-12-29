import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/backup/add_list.dart';
import 'package:konsou/backup/restore_copy.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/edit_clock.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/net/net_timings.dart';
import 'package:konsou/sync/drive_client.dart';
import 'package:konsou/sync/drive_sync.dart';
import 'package:konsou/sync/merge_aside.dart';
import 'package:konsou/sync/google_sign_in.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:konsou/sync/packed_record.dart';
import 'package:konsou/sync/sync_record.dart';

import '../support/fake_google.dart';
import '../support/sync_rows.dart';
import '../support/test_services.dart';

final _now = DateTime.utc(2026, 11, 8, 12);

/// One device: its own databases and tokens, talking to the shared fake Drive.
class FakeDevice {
  FakeDevice(this.folder, this.databases, this.sync, this.timers);

  final Directory folder;
  final Databases databases;
  final DriveSync sync;
  final List<(Duration, void Function())> timers;

  Future<SyncRecord> readRecord() => readLocalRecord(databases.record);

  Future<void> save(SyncRecord changed) =>
      writeLocalRecord(databases.record, changed);
}

void main() {
  late FakeGoogle google;
  final folders = <Directory>[];
  final devices = <FakeDevice>[];
  var clock = _now;

  Future<FakeDevice> buildDevice({
    bool signedIn = true,
    TokenStore? tokenStore,
  }) async {
    final folder = Directory.systemTemp.createTempSync('konsou_sync_test');
    folders.add(folder);
    final databases = await openDatabases(folder);
    final memory = MemoryTokenStore();
    final store = tokenStore ?? memory;
    if (signedIn) {
      memory.tokens = GoogleTokens(
        accessToken: google.validToken,
        refreshToken: 'refresh-1',
        expiresAt: _now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
        email: 'owner@example.com',
      );
    }
    final signIn = GoogleSignIn(
      clientId: 'client',
      clientSecret: 'secret',
      client: google.client,
      store: store,
      openBrowser: (_) async {},
      now: () => _now,
    );
    final timers = <(Duration, void Function())>[];
    final device = FakeDevice(
      folder,
      databases,
      DriveSync(
        record: databases.record,
        drive: DriveClient(
          client: google.client,
          accessToken: signIn.accessToken,
        ),
        signIn: signIn,
        now: () => clock,
        startTimer: (delay, callback) {
          timers.add((delay, callback));
          return Timer(const Duration(days: 1), () {});
        },
      ),
      timers,
    );
    devices.add(device);
    return device;
  }

  setUp(() {
    google = FakeGoogle();
    clock = _now;
  });

  tearDown(() async {
    for (final device in devices) {
      device.sync.dispose();
      await device.databases.close();
    }
    for (final folder in folders) {
      folder.deleteSync(recursive: true);
    }
    devices.clear();
    folders.clear();
  });

  test('the first sync uploads the record, the next one with no change sends nothing', () async {
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));

    final report = await pc.sync.run();
    expect(report!.wentUp, 1);
    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.readRecord(), (await pc.readRecord()).toJson());
    expect(google.readRecord(), isNot(contains('"name":"')));

    google.asked.clear();
    await pc.sync.run();
    expect(google.uploads, 1);
    expect(
      google.asked.where(
        (a) => a.startsWith('GET www.googleapis.com/drive/v3/files/'),
      ),
      isEmpty,
    );
  });

  test('offline after a restart it still says when it last synced', () async {
    final pc = await buildDevice();
    await pc.sync.run();
    final reopened = DriveSync(
      record: pc.databases.record,
      drive: pc.sync.drive,
      signIn: pc.sync.signIn,
      now: () => _now,
      startTimer: (_, _) => Timer(const Duration(days: 1), () {}),
    );
    addTearDown(reopened.dispose);
    google.driveFailure = 503;
    await reopened.run();
    expect(reopened.status.phase, SyncPhase.waiting);
    expect(reopened.status.lastSyncedAt!.isAtSameMomentAs(_now), isTrue);
  });

  test(
    'the same title added on two devices ends as one entry on both',
    () async {
      final pc = await buildDevice();
      final phone = await buildDevice();
      await pc.save(
        SyncRecord(entries: [buildEntry('pc-id', addedAt: 100, malId: 52991)]),
      );
      await phone.save(
        SyncRecord(
          entries: [
            buildEntry(
              'phone-id',
              addedAt: 50,
              malId: 52991,
              episodes: 3,
              progressAt: 60,
            ),
          ],
        ),
      );

      await pc.sync.run();
      await phone.sync.run();
      await pc.sync.run();

      final onPc = await pc.readRecord();
      final onPhone = await phone.readRecord();
      expect(onPc.toJson(), onPhone.toJson());
      expect(onPc.entries.single['entry_id'], 'phone-id');
      expect(onPc.entries.single['episodes_watched'], 3);
    },
  );

  test(
    'edits on both devices meet, each group keeping the later one',
    () async {
      final pc = await buildDevice();
      final phone = await buildDevice();
      await pc.save(SyncRecord(entries: [buildEntry('x', malId: 1)]));
      await pc.sync.run();
      await phone.sync.run();

      await pc.save(
        SyncRecord(
          entries: [buildEntry('x', malId: 1, notes: 'pc', notesAt: 500)],
        ),
      );
      await phone.save(
        SyncRecord(
          entries: [buildEntry('x', malId: 1, episodes: 5, progressAt: 400)],
        ),
      );
      await pc.sync.run();
      await phone.sync.run();
      await pc.sync.run();

      final onPc = await pc.readRecord();
      expect(onPc.toJson(), (await phone.readRecord()).toJson());
      expect(onPc.entries.single['notes'], 'pc');
      expect(onPc.entries.single['episodes_watched'], 5);
    },
  );

  test(
    'a phone whose clock runs behind still wins with its later edit',
    () async {
      final pc = await buildDevice();
      final phone = await buildDevice();
      await pc.save(SyncRecord(entries: [buildEntry('x', progressAt: 9000)]));
      await pc.sync.run();
      await phone.sync.run();

      final behind = DateTime.fromMillisecondsSinceEpoch(1000);
      final editAt = await readEditTime(phone.databases.record, behind);
      await phone.save(
        SyncRecord(entries: [buildEntry('x', episodes: 2, progressAt: editAt)]),
      );
      await phone.sync.run();
      await pc.sync.run();

      expect((await pc.readRecord()).entries.single['episodes_watched'], 2);
    },
  );

  test(
    'a removal on one device clears the other, finished watches too',
    () async {
      final pc = await buildDevice();
      final phone = await buildDevice();
      await pc.save(
        SyncRecord(
          entries: [buildEntry('a', malId: 1), buildEntry('b', malId: 2)],
          completions: [buildCompletion('a', 0, 5), buildCompletion('b', 0, 5)],
          alerts: [buildAlert('a', 9)],
        ),
      );
      await pc.sync.run();
      await phone.sync.run();
      expect((await phone.readRecord()).completions, hasLength(2));

      await EntryEdits(databases: pc.databases, now: () => _now).remove(['a']);
      await pc.sync.run();
      await phone.sync.run();

      final onPhone = await phone.readRecord();
      expect(onPhone.entries.map((row) => row['entry_id']), ['b']);
      expect(onPhone.completions.map((row) => row['entry_id']), ['b']);
      expect(onPhone.alerts, isEmpty);
      expect(onPhone.deletions.map((row) => row['entry_id']), ['a']);
    },
  );

  test("the old app's list.json is merged in and never written", () async {
    const oldList =
        '{"version": 1, "exported_at": 1, "entries": ['
        '{"anilist_id": 21, "mal_id": 21, "title_romaji": "ONE PIECE", '
        '"status": "watching", "episodes_watched": 235, "added_at": 1669585154282, '
        '"updated_at": 1793390531000}]}';
    google.addFile(oldListFileName, oldList);
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('new', malId: 5)]));

    final report = await pc.sync.run();

    expect(report!.cameIn, 1);
    final ids = (await pc.readRecord()).entries.map(
      (entry) => entry['entry_id'],
    );
    expect(ids, ['legacy-21', 'new']);
    expect(google.file(oldListFileName)!.content, oldList);
    expect(google.file(recordFileName), isNotNull);
  });

  test('a file from a newer Konsou stops sync and is left alone', () async {
    final newer = jsonEncode({'format': recordFormat + 1, 'entries': []});
    google.addFile(recordFileName, newer);
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a')]));

    await pc.sync.run();

    expect(pc.sync.status.phase, SyncPhase.stopped);
    expect(pc.sync.status.stopReason, StopReason.updateKonsou);
    expect(google.file(recordFileName)!.content, newer);
    expect((await pc.readRecord()).entries, hasLength(1));
  });

  test("a damaged file on Drive is replaced by this device's record", () async {
    google.addFile(recordFileName, '{"format": 1, "entries": [');
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a')]));

    await pc.sync.run();

    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.readRecord(), (await pc.readRecord()).toJson());
    expect(google.file(damagedFileName)!.content, '{"format": 1, "entries": [');
  });

  group('the synced file is packed', () {
    String packOtherwise(String text) {
      final packed = base64.encode(
        GZipCodec(level: 1).encode(utf8.encode(text)),
      );
      return '{"format":3,"gzip":"$packed"}';
    }

    test('small, and one without the unpacking stops at it', () async {
      final pc = await buildDevice();
      await pc.save(
        SyncRecord(
          entries: [
            for (var i = 1; i <= 50; i++) buildEntry('é葬送 $i', malId: i),
          ],
        ),
      );
      await pc.sync.run();
      final file = google.file(recordFileName)!.content;
      final text = (await pc.readRecord()).toJson();
      expect(google.readRecord(), text);
      expect(file.length, lessThan(text.length / 3));
      // the way a Konsou from before reads it
      expect(() => SyncRecord.fromJson(file), throwsA(isA<NewerFormat>()));
    });

    test('one packed another way with the same inside is no news', () async {
      final pc = await buildDevice();
      await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));
      final theirs = packOtherwise((await pc.readRecord()).toJson());
      expect(theirs, isNot(packRecord((await pc.readRecord()).toJson())));
      google.addFile(recordFileName, theirs);
      await pc.sync.run();
      expect(pc.sync.status.phase, SyncPhase.synced);
      expect(google.uploads, 0);
      expect(google.file(recordFileName)!.content, theirs);
    });

    test('one from before is read, and packed at the next change', () async {
      final before = SyncRecord(entries: [buildEntry('a', malId: 1)]).toJson();
      google.addFile(recordFileName, before);
      final pc = await buildDevice();
      expect((await pc.sync.run())!.cameIn, 1);
      expect(google.file(recordFileName)!.content, before);

      await pc.save(
        SyncRecord(
          entries: [buildEntry('a', malId: 1), buildEntry('b', malId: 2)],
        ),
      );
      await pc.sync.run();
      expect(google.uploads, 1);
      expect(google.file(recordFileName)!.content, isNot(contains('entries')));
      expect(google.readRecord(), contains('"b"'));
    });

    for (final (how, damage) in <(String, String Function(String))>[
      ('cut off', (file) => file.substring(0, file.length ~/ 2)),
      ('not packed', (_) => '{"format":3,"gzip":"bm90IHBhY2tlZA=="}'),
      (
        'with half of it inside',
        (file) {
          final bytes = base64.decode(
            (jsonDecode(file) as Map<String, dynamic>)['gzip'] as String,
          );
          final half = base64.encode(bytes.sublist(0, bytes.length ~/ 2));
          return '{"format":3,"gzip":"$half"}';
        },
      ),
    ]) {
      test('a damaged one, $how, is kept beside and replaced', () async {
        final pc = await buildDevice();
        await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));
        final broken = damage(packRecord((await pc.readRecord()).toJson()));
        google.addFile(recordFileName, broken);
        await pc.sync.run();
        expect(pc.sync.status.phase, SyncPhase.synced);
        expect(google.file(damagedFileName)!.content, broken);
        expect(google.readRecord(), (await pc.readRecord()).toJson());
      });
    }
  });

  test('an upload Drive holds differently goes up again', () async {
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a')]));
    google.spoil = (content) => content.substring(0, 20);
    await pc.sync.run();
    expect(pc.sync.status.phase, SyncPhase.waiting);

    google.spoil = null;
    await pc.sync.run();
    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.readRecord(), (await pc.readRecord()).toJson());
  });

  group('two lists at a sign-in', () {
    late FakeDevice phone;

    setUp(() async {
      google.addFile(
        recordFileName,
        SyncRecord(
          entries: [
            for (var id = 1; id <= 5; id++) buildEntry('pc-$id', malId: id),
          ],
        ).toJson(),
      );
      phone = await buildDevice();
      await phone.save(
        SyncRecord(
          entries: [
            buildEntry('phone-5', malId: 5, addedAt: 9),
            buildEntry('phone-6', malId: 6, addedAt: 9),
          ],
        ),
      );
    });

    Future<List<Object?>> readIds() async => [
      for (final entry in (await phone.readRecord()).entries) entry['entry_id'],
    ];

    test('are counted, and nothing changes by it', () async {
      final before = google.file(recordFileName)!.content;
      expect(await phone.sync.compareLists(), (
        here: 2,
        onDrive: 5,
        onBoth: 1,
        removed: 0,
      ));
      expect(await readIds(), ['phone-5', 'phone-6']);
      expect(google.file(recordFileName)!.content, before);
      expect(google.uploads, 0);
    });

    test('are put together', () async {
      await phone.sync.join();
      expect(await readIds(), [
        for (var id = 1; id <= 5; id++) 'pc-$id',
        'phone-6',
      ]);
      expect(phone.sync.status.titles, 6);
      expect(google.readRecord(), contains('phone-6'));
    });

    test("or Drive's takes the place of the one here", () async {
      final before = google.file(recordFileName)!.content;
      await phone.sync.keepJoin(takeDrives: true);
      await phone.sync.join();
      expect(await readIds(), [for (var id = 1; id <= 5; id++) 'pc-$id']);
      expect(phone.sync.status.titles, 5);
      // no title is removed from Drive or another device by it
      expect(google.file(recordFileName)!.content, before);
    });

    test("Drive's waits for the connection, the one here stays", () async {
      google.driveFailure = 503;
      await phone.sync.keepJoin(takeDrives: true);
      await phone.sync.join();
      expect(await readIds(), ['phone-5', 'phone-6']);
      google.driveFailure = null;
      await phone.sync.run();
      expect(await readIds(), [for (var id = 1; id <= 5; id++) 'pc-$id']);
      // only the sign-in's own sync replaces anything
      await phone.save(SyncRecord(entries: [buildEntry('new', malId: 9)]));
      await phone.sync.run();
      expect(await readIds(), contains('new'));
    });

    test("Drive's still takes its place after a restart, and what was here is "
        'saved first', () async {
      google.driveFailure = 503;
      await phone.sync.keepJoin(takeDrives: true);
      await phone.sync.join();
      google.driveFailure = null;
      final before = google.file(recordFileName)!.content;
      Object? saved;
      final reopened = DriveSync(
        record: phone.databases.record,
        drive: phone.sync.drive,
        signIn: phone.sync.signIn,
        beforeLateReplace: () async => saved = await readIds(),
        now: () => clock,
      );
      addTearDown(reopened.dispose);
      await reopened.run();
      expect(saved, ['phone-5', 'phone-6']);
      expect(await readIds(), [for (var id = 1; id <= 5; id++) 'pc-$id']);
      expect(google.file(recordFileName)!.content, before);
    });

    test('a damaged list in Drive never empties the one here', () async {
      google.file(recordFileName)!.content = '{"format": 1, "entries": [';
      await phone.sync.keepJoin(takeDrives: true);
      await phone.sync.join();
      expect(await readIds(), ['phone-5', 'phone-6']);
    });

    test("the old app's list counts as Drive's, whenever it changed", () async {
      google.addFile(
        oldListFileName,
        '{"version": 1, "exported_at": 1, "entries": ['
        '{"anilist_id": 21, "mal_id": 21, "title_romaji": "ONE PIECE", '
        '"status": "watching", "episodes_watched": 235, '
        '"added_at": 1669585154282, "updated_at": 1793390531000}]}',
      );
      expect((await phone.sync.compareLists()).onDrive, 6);
      await phone.sync.join();
      expect(await readIds(), contains('legacy-21'));
    });
  });

  test('a revoked sign-in stops sync until the user signs in again', () async {
    final pc = await buildDevice();
    google.validToken = 'only-after-refresh';
    google.refreshAnswer = 400;

    await pc.sync.run();

    expect(pc.sync.status.phase, SyncPhase.stopped);
    expect(pc.sync.status.stopReason, StopReason.signInAgain);
  });

  test(
    'a key store that cannot be read stops sync for a new sign-in',
    () async {
      final pc = await buildDevice(tokenStore: BrokenTokenStore());

      await pc.sync.run();

      expect(pc.sync.status.phase, SyncPhase.stopped);
      expect(pc.sync.status.stopReason, StopReason.signInAgain);
      expect(google.asked, isEmpty);
    },
  );

  test('Close never throws, even when the key store fails', () async {
    final pc = await buildDevice(tokenStore: BrokenTokenStore());
    await expectLater(pc.sync.runBeforeClose(), completes);
  });

  test('Drive not answering waits and retries on the backoff', () async {
    final pc = await buildDevice();
    google.driveFailure = 503;

    await pc.sync.run();
    expect(pc.sync.status.phase, SyncPhase.waiting);
    expect(pc.timers.last.$1, const Duration(seconds: 5));

    await pc.sync.run();
    expect(pc.timers.last.$1, const Duration(seconds: 10));

    for (var i = 0; i < 5; i++) {
      await pc.sync.run();
    }
    expect(pc.timers.last.$1, NetTimings.syncBackoffLongest);

    google.driveFailure = null;
    final synced = pc.sync.statuses.firstWhere(
      (status) => status.phase == SyncPhase.synced,
    );
    pc.timers.last.$2();
    await synced;
  });

  test('not signed in is off and asks Drive nothing', () async {
    final pc = await buildDevice(signedIn: false);
    expect(pc.sync.status.isKnown, isFalse);
    await pc.sync.run();
    expect(pc.sync.status.phase, SyncPhase.off);
    expect(pc.sync.status.isKnown, isTrue);
    expect(google.asked, isEmpty);
  });

  test('coming back asks Drive for news, and syncs when there is', () async {
    final pc = await buildDevice();
    // the start's own sync comes first
    await pc.sync.runOnReturn();
    expect(google.asked, isEmpty);

    await pc.sync.run();
    google.asked.clear();
    await pc.sync.runOnReturn();
    expect(google.asked, ['GET www.googleapis.com/drive/v3/files/id-1']);

    google.addFile(
      recordFileName,
      SyncRecord(entries: [buildEntry('phone', malId: 9)]).toJson(),
    );
    google.files.remove('id-1');
    await pc.sync.runOnReturn();
    expect((await pc.readRecord()).entries.single['entry_id'], 'phone');
  });

  test('coming back tries a lost connection again at once', () async {
    final pc = await buildDevice();
    google.driveFailure = 503;
    await pc.sync.run();
    google.driveFailure = null;
    await pc.sync.runOnReturn();
    expect(pc.sync.status.phase, SyncPhase.synced);
  });

  test(
    'a full Google storage stops sync, and coming back tries again',
    () async {
      final pc = await buildDevice();
      await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));
      google
        ..uploadFailure = 403
        ..failureBody =
            '{"error": {"errors": [{"domain": "global", '
            '"reason": "storageQuotaExceeded"}], "code": 403}}';
      await pc.sync.run();
      expect(pc.sync.status.phase, SyncPhase.stopped);
      expect(pc.sync.status.stopReason, StopReason.driveFull);
      expect(pc.timers, isEmpty);

      google.uploadFailure = null;
      final tries = <SyncStatus>[];
      pc.sync.statuses.listen(tries.add);
      await pc.sync.runOnReturn();
      await pumpEventQueue();
      // the try still says why sync had stopped
      expect(tries.first.phase, SyncPhase.syncing);
      expect(tries.first.stopReason, StopReason.driveFull);
      expect(tries.last.phase, SyncPhase.synced);
      expect(tries.last.stopReason, isNull);
    },
  );

  test('any other refusal waits', () async {
    final pc = await buildDevice();
    google.uploadFailure = 403;
    for (final body in [
      '',
      '<html>',
      '{"error": {"errors": [{"reason": "userRateLimitExceeded"}]}}',
    ]) {
      google.failureBody = body;
      await pc.sync.run();
      expect(pc.sync.status.phase, SyncPhase.waiting);
    }
  });

  test('a dead token that looks good is refreshed once', () async {
    final pc = await buildDevice();
    google.validToken = 'only-after-refresh';
    await pc.sync.run();
    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.asked.where((line) => line.contains('oauth2')), hasLength(1));
  });

  test('signing out during a sync is off, not stopped', () async {
    final pc = await buildDevice();
    google
      ..validToken = 'only-after-refresh'
      ..onRefresh = pc.sync.signIn.signOut;
    final seen = <SyncPhase>[];
    pc.sync.statuses.listen((status) => seen.add(status.phase));
    await pc.sync.run();
    await pumpEventQueue();
    expect(seen, [SyncPhase.syncing, SyncPhase.off]);
    expect(await pc.sync.signIn.isSignedIn(), isFalse);
  });

  test('what came in is told even when nothing can go up', () async {
    google.addFile(
      recordFileName,
      SyncRecord(entries: [buildEntry('b', malId: 2)]).toJson(),
    );
    google.uploadFailure = 503;
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));
    final merges = <SyncReport>[];
    pc.sync.merges.listen(merges.add);
    // a screen's own read of the entries hears of it too
    final record = pc.databases.record;
    final counts = <int>[];
    final reader = record
        .select(record.entry)
        .watch()
        .listen((entries) => counts.add(entries.length));
    addTearDown(reader.cancel);

    await pc.sync.run();
    await pc.sync.run();
    await pumpEventQueue();
    expect(merges.map((report) => (report.cameIn, report.changed)), [
      (1, true),
      (0, false),
    ]);
    expect(counts.last, 2);
  });

  group('a title brought back before this device heard of its removal', () {
    late FakeDevice other;

    // Drive holds what is left after the other device removed three titles
    setUp(() async {
      other = await buildDevice();
      await other.save(
        SyncRecord(
          entries: [
            buildEntry('gone', malId: 1, score: 8, scoreAt: 5),
            buildEntry('legacy-2', malId: 2),
            buildEntry('left', malId: 3),
          ],
          completions: [buildCompletion('gone', 0, 7)],
          alerts: [buildAlert('gone', 9)],
        ),
      );
      await other.sync.run();
    });
    Future<void> remove(List<String> ids) async {
      await EntryEdits(
        databases: other.databases,
        now: () => clock,
      ).remove(ids);
      await other.sync.run();
    }

    Future<List<Object?>> pages(FakeDevice device) async => [
      for (final entry in (await device.readRecord()).entries)
        ((entry['references']! as List).single as Map)['provider_id'],
    ]..sort();

    test('by a backup file, ahead of the sign-in', () async {
      final backup = await other.readRecord();
      await remove(['gone', 'legacy-2']);
      final pc = await buildDevice();
      await addList(pc.databases, (
        record: backup,
        names: const {'gone': 'Alpha'},
        unread: 0,
      ));

      await pc.sync.run();
      expect(await pages(pc), [1, 2, 3]);
      final here = await pc.readRecord();
      final back = here.entries.firstWhere((entry) => entry['score'] == 8);
      expect(back['entry_id'], isNot('gone'));
      expect(here.completions.single['entry_id'], back['entry_id']);
      expect(here.alerts.single['entry_id'], back['entry_id']);
      expect(
        (await readEntryNames(pc.databases.record))[back['entry_id']],
        'Alpha',
      );
      // and stays, on both
      await other.sync.run();
      await pc.sync.run();
      expect(await pages(other), [1, 2, 3]);
      expect((await pc.readRecord()).toJson(), here.toJson());
    });

    test('but not by the old list the app adds by itself', () async {
      final oldList = await other.readRecord();
      await remove(['legacy-2']);
      final pc = await buildDevice();
      await addList(pc.databases, (
        record: oldList,
        names: const {},
        unread: 0,
      ), asked: false);
      await pc.sync.run();
      expect(await pages(pc), [1, 3]);
    });

    test('by going back to a copy while offline', () async {
      final pc = await buildDevice();
      await pc.sync.run();
      await saveDailyCopy(pc.folder, _now);
      await remove(['gone', 'legacy-2']);
      google.driveFailure = 503;
      final copy = (await listLocalCopies(pc.folder)).single;
      await restoreCopy(pc.databases, copy.file, _now);
      await pc.sync.run();
      expect(pc.sync.status.phase, SyncPhase.waiting);

      google.driveFailure = null;
      await pc.sync.run();
      expect(await pages(pc), [1, 2, 3]);

      // a removal after that is final again
      final gone =
          (await pc.readRecord()).entries.firstWhere(
                (entry) => entry['score'] == 8,
              )['entry_id']!
              as String;
      await other.sync.run();
      await remove([gone]);
      await pc.sync.run();
      expect(await pages(pc), [2, 3]);
    });
  });

  test('a change syncs shortly after the last one', () async {
    final pc = await buildDevice();
    pc.sync.noteChange();
    pc.sync.noteChange();
    expect(pc.timers.map((timer) => timer.$1), [
      NetTimings.syncChangeDelay,
      NetTimings.syncChangeDelay,
    ]);
  });

  group('while it is open', () {
    late FakeDevice pc;
    late FakeDevice phone;

    setUp(() async {
      pc = await buildDevice();
      phone = await buildDevice();
      await pc.sync.run();
      await phone.sync.run();
    });

    test('another device\'s change comes in at the next look', () async {
      await pc.save(SyncRecord(entries: [buildEntry('new', malId: 3)]));
      await pc.sync.run();
      phone.sync.startLooking();
      final (gap, look) = phone.timers.last;
      expect(gap, NetTimings.syncQuickLookGap);
      final asked = phone.timers.length;
      look();
      expect(phone.timers, hasLength(greaterThan(asked)));
      await phone.sync.statuses.firstWhere(
        (status) => status.phase == SyncPhase.synced,
      );
      expect((await phone.readRecord()).entries, hasLength(1));
    });

    test('a look with no news sends and shows nothing but the time', () async {
      google.asked.clear();
      clock = _now.add(const Duration(minutes: 5));
      final phases = <SyncPhase>[];
      phone.sync.statuses.listen((status) => phases.add(status.phase));
      await phone.sync.look();
      await pumpEventQueue();
      expect(google.asked, hasLength(1));
      expect(phases, [SyncPhase.synced]);
      expect(phone.sync.status.lastSyncedAt, clock);
    });

    test('it looks quickly for a while, and slower at rest', () async {
      phone.sync.startLooking();
      clock = clock.add(NetTimings.syncQuickFor);
      phone.timers.last.$2();
      expect(phone.timers.last.$1, NetTimings.syncLookGap);

      // used again: at once, not after the long gap
      phone.sync.noteUse();
      expect(phone.timers.last.$1, NetTimings.syncQuickLookGap);
      final asked = phone.timers.length;
      phone.sync.noteUse();
      expect(phone.timers, hasLength(asked));
    });

    test('news makes it look quickly again', () async {
      phone.sync.startLooking();
      clock = clock.add(NetTimings.syncQuickFor);
      await pc.save(SyncRecord(entries: [buildEntry('new', malId: 3)]));
      await pc.sync.run();
      await phone.sync.look();
      phone.timers.last.$2();
      expect(phone.timers.last.$1, NetTimings.syncQuickLookGap);
    });

    test('nothing is asked while the pointer or a key is used', () async {
      phone.sync.startLooking();
      google.asked.clear();
      phone.sync.noteUse();
      phone.timers.last.$2();
      expect(phone.timers.last.$1, NetTimings.syncUseRest);
      await pumpEventQueue();
      expect(google.asked, isEmpty);

      clock = clock.add(NetTimings.syncUseRest);
      phone.timers.last.$2();
      await until(() => google.asked.isNotEmpty);
    });

    test('hidden it stays quiet, whatever is used', () async {
      phone.sync
        ..startLooking()
        ..stopLooking();
      clock = clock.add(NetTimings.syncQuickFor);
      final asked = phone.timers.length;
      phone.sync.noteUse();
      expect(phone.timers, hasLength(asked));
    });

    test('quiet looks close together are not told', () async {
      var told = 0;
      phone.sync.statuses.listen((_) => told++);
      clock = clock.add(NetTimings.syncQuickLookGap);
      await phone.sync.look();
      await pumpEventQueue();
      expect(told, 0);
    });

    test('one look without an answer is no lost connection', () async {
      google.driveFailure = 503;
      await phone.sync.look();
      expect(phone.sync.status.phase, SyncPhase.synced);
      await phone.sync.look();
      expect(phone.sync.status.phase, SyncPhase.waiting);
    });

    test('what old Konsou writes comes in as well', () async {
      google.addFile(oldListFileName, writeOldList([1]));
      await phone.sync.run();
      expect(phone.sync.status.titles, 1);
      google.file(oldListFileName)!
        ..content = writeOldList([1, 2])
        ..version += 1;
      await phone.sync.look();
      expect(phone.sync.status.titles, 2);
    });
  });

  test('an old list gone from Drive is not looked for again', () async {
    google.addFile(oldListFileName, writeOldList([1]));
    final phone = await buildDevice();
    await phone.sync.run();
    google.files.remove('id-1');
    await phone.sync.look();
    google.asked.clear();
    await phone.sync.look();
    expect(google.asked, ['GET www.googleapis.com/drive/v3/files/id-2']);
    expect(phone.sync.status.titles, 1);
  });

  test('Close uploads only what is not on Drive yet', () async {
    final pc = await buildDevice();
    await pc.sync.run();
    expect(google.uploads, 1);

    await pc.sync.runBeforeClose();
    expect(google.uploads, 1);

    await pc.save(SyncRecord(entries: [buildEntry('late', malId: 3)]));
    await pc.sync.runBeforeClose();
    expect(google.uploads, 2);
  });

  test('a new file at the same version number is still downloaded', () async {
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a', malId: 1)]));
    await pc.sync.run();

    // another account, or drive's app data deleted and made again: version 1
    google.files.clear();
    google.addFile(
      recordFileName,
      SyncRecord(entries: [buildEntry('b', malId: 2)]).toJson(),
    );
    await pc.sync.run();

    final ids = (await pc.readRecord()).entries.map((e) => e['entry_id']);
    expect(ids, ['a', 'b']);
    expect(google.readRecord(), contains('"a"'));
  });

  test('a file that reads but cannot be saved is replaced too', () async {
    final broken = SyncRecord(entries: [buildEntry('x', score: 11, scoreAt: 5)])
        .toJson();
    google.addFile(recordFileName, broken);
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a')]));

    await pc.sync.run();

    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.file(recordFileName)!.content, isNot(broken));
    expect((await pc.readRecord()).entries.single['entry_id'], 'a');
  });

  test('the newest time seen is kept even when the upload fails', () async {
    final pc = await buildDevice();
    final phone = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('x', progressAt: 9000)]));
    await pc.sync.run();
    await phone.save(SyncRecord(entries: [buildEntry('y', progressAt: 10)]));

    google.uploadFailure = 503;
    await phone.sync.run();

    expect(phone.sync.status.phase, SyncPhase.waiting);
    final behind = DateTime.fromMillisecondsSinceEpoch(1000);
    expect(await readEditTime(phone.databases.record, behind), 9001);
  });

  test(
    'when two devices each made the file, both settle on the oldest',
    () async {
      google.addFile(
        recordFileName,
        SyncRecord(entries: [buildEntry('first')]).toJson(),
      );
      google.addFile(
        recordFileName,
        SyncRecord(entries: [buildEntry('second')]).toJson(),
      );
      final pc = await buildDevice();
      await pc.save(SyncRecord(entries: [buildEntry('mine')]));

      await pc.sync.run();

      expect(google.readRecord(id: 'id-1'), contains('"first"'));
      expect(google.readRecord(id: 'id-1'), contains('"mine"'));
      expect(google.readRecord(id: 'id-2'), isNot(contains('"first"')));
      expect(
        google.asked,
        contains('PATCH www.googleapis.com/upload/drive/v3/files/id-1'),
      );
    },
  );

  test('an old list.json that is not a list is passed over', () async {
    google.addFile(oldListFileName, '[1, 2, 3]');
    final pc = await buildDevice();
    await pc.save(SyncRecord(entries: [buildEntry('a')]));

    await pc.sync.run();

    expect(pc.sync.status.phase, SyncPhase.synced);
    expect(google.file(recordFileName), isNotNull);
  });

  group('a merge tells which titles another device', () {
    late FakeDevice pc;
    late FakeDevice phone;
    late List<Set<String>> news;

    setUp(() async {
      phone = await buildDevice();
      await phone.save(
        SyncRecord(
          entries: [
            for (final (index, id) in ['a', 'b', 'c'].indexed)
              buildEntry(id, malId: index + 1, progressAt: 5),
          ],
        ),
      );
      await phone.sync.run();
      pc = await buildDevice();
      news = [];
      pc.sync.merges.listen((report) => news.add(report.news));
    });

    test('changed or added, once its list is here', () async {
      await pc.sync.run();
      expect(news.single, isEmpty);
      final record = await phone.readRecord();
      await phone.save(
        SyncRecord(
          entries: [
            for (final entry in record.entries)
              switch (entry['entry_id']) {
                'a' => {
                  ...entry,
                  'episodes_watched': 4,
                  'progress_changed_at': 9,
                },
                'b' => {...entry, 'plan_rank': 7, 'progress_changed_at': 9},
                _ => entry,
              },
            buildEntry('d', malId: 9),
          ],
        ),
      );
      await phone.sync.run();
      await pc.sync.run();
      expect(news.last, {'a', 'd'});
    });

    test('not where two lists are put together at a sign-in', () async {
      await pc.save(SyncRecord(entries: [buildEntry('x', malId: 8)]));
      await pc.sync.run();
      expect((await pc.readRecord()).entries, hasLength(4));
      expect(news.expand((ids) => ids), isEmpty);
    });
  });
}

class BrokenTokenStore implements TokenStore {
  @override
  Future<GoogleTokens?> read() async => throw const FormatException('broken');

  @override
  Future<void> write(GoogleTokens tokens) async {}

  @override
  Future<void> clear() async {}
}
