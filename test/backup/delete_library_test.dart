import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart' show saveDailyCopy;
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:konsou/sync/sync_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/fake_google.dart';
import '../support/sync_rows.dart';
import '../support/test_services.dart';

/// A device with its own databases, on the one fake Drive.
typedef _Device = ({
  Databases databases,
  Services services,
  MemoryTokenStore store,
  ProviderContainer container,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeGoogle google;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    google = FakeGoogle();
  });

  Future<_Device> open({bool signedIn = true}) async {
    final folder = Directory.systemTemp.createTempSync('konsou_delete');
    final databases = await openDatabases(folder);
    addTearDown(() async {
      await databases.close();
      folder.deleteSync(recursive: true);
    });
    final store = MemoryTokenStore();
    if (signedIn) store.tokens = buildTokens(google);
    final services = Services(
      databases: databases,
      keys: const Keys(
        malClientId: '',
        googleClientId: 'google',
        googleClientSecret: 'secret',
      ),
      coversFolder: Directory('${folder.path}/covers'),
      client: google.client,
      tokenStore: store,
      openBrowser: (_) async {},
    );
    final container = openContainer(services);
    return (
      databases: databases,
      services: services,
      store: store,
      container: container,
    );
  }

  Future<List<Object?>> titles(_Device device) async => [
    for (final entry in (await readLocalRecord(
      device.databases.record,
    )).entries)
      entry['entry_id'],
  ];
  List<Object?> onDrive() => [
    for (final entry in SyncRecord.fromJson(
      google.file('record.json')!.content,
    ).entries)
      entry['entry_id'],
  ];
  Future<void> delete(_Device device, {required bool everywhere}) => device
      .container
      .read(listFilesProvider.notifier)
      .deleteLibrary(everywhere: everywhere);
  String? toast(_Device device) =>
      device.container.read(toastHostProvider).shown?.text;

  Future<void> goBack(_Device device) async {
    final copies = await device.container.read(localCopiesProvider.future);
    await device.container
        .read(listFilesProvider.notifier)
        .goBackTo(copies.first);
  }

  test(
    'here only: Drive keeps its list and gives it back on sign-in',
    () async {
      final device = await open();
      await addEntry(device.databases, 'a', malId: 1);
      await device.services.sync!.run();
      // an edit Drive has not seen goes up before the library leaves
      await addEntry(device.databases, 'b', malId: 2);

      await delete(device, everywhere: false);
      expect(toast(device), libraryDeletedToast.text);
      expect(await titles(device), isEmpty);
      expect(device.store.tokens, isNull);
      expect(onDrive(), ['a', 'b']);

      device.store.tokens = buildTokens(google);
      await device.services.sync!.run();
      expect(await titles(device), ['a', 'b']);
      expect(onDrive(), ['a', 'b']);
    },
  );

  test('everywhere: Drive and the other devices lose it', () async {
    final device = await open();
    final other = await open();
    await addEntry(other.databases, 'legacy-7', malId: 7);
    await other.services.sync!.run();
    await addEntry(device.databases, 'a', malId: 1);

    // what the other device added comes in first, and goes too
    await delete(device, everywhere: true);
    await device.services.sync!.run();
    expect(await titles(device), isEmpty);
    expect(onDrive(), isEmpty);
    expect(device.store.tokens, isNotNull);
    await other.services.sync!.run();
    expect(await titles(other), isEmpty);
  });

  for (final everywhere in [true, false]) {
    test(
      'the copy made first brings it back (everywhere: $everywhere)',
      () async {
        final device = await open();
        await addEntry(device.databases, 'a', name: 'Alpha', malId: 1);
        await delete(device, everywhere: everywhere);
        expect(await titles(device), isEmpty);
        await goBack(device);
        expect(await titles(device), hasLength(1));
        expect((await readEntryNames(device.databases.record)).values, [
          'Alpha',
        ]);
      },
    );
  }

  test('a title removed before still comes back from a copy', () async {
    final device = await open();
    await addEntry(device.databases, 'a', malId: 1);
    await addEntry(device.databases, 'b', malId: 2);
    await saveDailyCopy(device.services.dataFolder, DateTime.now());
    await EntryEdits(databases: device.databases).remove(['a']);
    await delete(device, everywhere: false);

    final copies = await device.container.read(localCopiesProvider.future);
    await device.container
        .read(listFilesProvider.notifier)
        .goBackTo(copies.firstWhere((copy) => copy.titles == 2));
    expect(await titles(device), hasLength(2));
    device.store.tokens = buildTokens(google);
    await device.services.sync!.run();
    expect(await titles(device), hasLength(2));
  });

  test('here only: another account signed in later keeps its titles', () async {
    final device = await open();
    await addEntry(device.databases, 'legacy-7', malId: 7);
    await EntryEdits(databases: device.databases).remove(['legacy-7']);
    await delete(device, everywhere: false);
    expect(await titles(device), isEmpty);

    // the same old list was brought into the other account
    google.files.clear();
    google.addFile(
      'record.json',
      SyncRecord(entries: [buildEntry('legacy-7', malId: 7)]).toJson(),
    );
    device.store.tokens = buildTokens(google);
    await device.services.sync!.run();
    expect(await titles(device), ['legacy-7']);
    expect(onDrive(), ['legacy-7']);
  });

  test('with Google away the library still goes', () async {
    final device = await open();
    await addEntry(device.databases, 'a', malId: 1);
    google.driveFailure = 503;
    await delete(device, everywhere: false);
    expect(await titles(device), isEmpty);
  });

  test('settings stay', () async {
    final device = await open(signedIn: false);
    await addEntry(device.databases, 'a', malId: 1);
    await device.databases.record.writeSetting(streamerModeKey, 'true', 1);
    await delete(device, everywhere: false);
    expect(await device.databases.record.readSetting(streamerModeKey), 'true');
  });
}
