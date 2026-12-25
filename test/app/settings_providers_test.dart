import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/backup/delete_library.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/edit_clock.dart';
import 'package:konsou/library/load_library.dart';
import 'package:konsou/library/title_language.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:konsou/sync/sync_record.dart';

import '../support/detail_rows.dart';
import '../support/test_services.dart';

void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;
  final streamer = switchSettingProvider(streamerModeKey);

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_settings_providers');
    databases = await openDatabases(folder);
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          buildOfflineServices(databases, folder),
        ),
        coverStoreProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('a switch says nothing until it is read, then keeps it', () async {
    await databases.record.writeSetting(streamerModeKey, 'true', 1);
    final page = container.listen(streamer, (_, _) {});
    expect(page.read(), isNull);
    await until(() => page.read() != null);
    expect(page.read(), isTrue);

    // Settings left and opened again
    page.close();
    await pumpEventQueue();
    expect(container.read(streamer), isTrue);
  });

  test('a switch shows a press at once and saves it', () async {
    final saving = container.read(streamer.notifier).set(on: true);
    expect(container.read(streamer), isTrue);
    await saving;
    expect(await databases.record.readSetting(streamerModeKey), 'true');
    await container.read(streamer.notifier).set(on: false);
    expect(await databases.record.readSetting(streamerModeKey), 'false');
  });

  test('a switch that cannot be saved goes back', () async {
    await until(() => container.read(streamer) != null);
    await databases.record.customStatement(
      'ALTER TABLE setting RENAME TO setting_away',
    );
    await container.read(streamer.notifier).set(on: true);
    expect(container.read(streamer), isFalse);
  });

  group('title names', () {
    test('start at what was saved', () async {
      await databases.record.writeSetting(titleLanguageKey, 'native', 1);
      container.listen(titleNamesProvider, (_, _) {});
      await until(
        () => container.read(titleNamesProvider) == TitleLanguage.japanese,
      );
    });

    test('follow a pick that comes in with a sync', () async {
      await until(
        () => container.read(titleNamesProvider) == TitleLanguage.romaji,
      );
      await writeLocalRecord(
        databases.record,
        SyncRecord(
          settings: [
            {'key': titleLanguageKey, 'value': 'english', 'updated_at': 2},
          ],
        ),
      );
      await until(
        () => container.read(titleNamesProvider) == TitleLanguage.english,
      );
    });

    test('a pick is saved and renames the library', () async {
      await addEntry(databases, 'a', malId: 1);
      await addTitle(databases, 1, null, english: 'Frieren');
      Future<String> name() async =>
          (await container.read(libraryRowsProvider.future)).single.name;
      container
        ..listen(titleNamesProvider, (_, _) {})
        ..listen(libraryRowsProvider, (_, _) {});
      expect(await name(), 'Title 1');
      await container
          .read(titleNamesProvider.notifier)
          .pick(TitleLanguage.english);
      expect(await name(), 'Frieren');
      expect(await readTitleLanguage(databases.record), TitleLanguage.english);
    });

    test('a pick is newer than what other devices sent', () async {
      const ahead = 9000000000000;
      await saveSeenTime(databases.record, ahead);
      container.listen(titleNamesProvider, (_, _) {});
      await container
          .read(titleNamesProvider.notifier)
          .pick(TitleLanguage.english);
      final saved = (await readLocalRecord(databases.record)).settings.single;
      expect(saved['updated_at'], greaterThan(ahead));
    });
  });

  test('the title count follows the list', () async {
    container.listen(titleCountProvider, (_, _) {});
    await addEntry(databases, 'a', malId: 1);
    await until(() => container.read(titleCountProvider).value == 1);
    await removeHere(databases.record);
    await until(() => container.read(titleCountProvider).value == 0);
  });

  test('without a cover store there is no size', () async {
    expect(await container.read(coversSizeProvider.future), isNull);
  });

  test('cleared covers are gone from the app at once', () async {
    final store = CoverStore(
      databases: databases,
      folder: Directory('${folder.path}/covers'),
      client: MockClient(
        (_) async => http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {'content-type': 'image/webp'},
        ),
      ),
      gate: RequestGate(wait: (_) async {}),
    );
    const url = 'https://cdn.myanimelist.net/images/anime/1/1.webp';
    await addDetail(databases, 1, '{"main_picture": {"medium": "$url"}}');
    await store.fetchCover(1, CoverSize.medium, lane: Lane.screen);
    final services = buildOfflineServices(databases, folder);
    final covers = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        coverStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(covers.dispose);
    covers.listen(coversSizeProvider, (_, _) {});
    expect(await covers.read(coversSizeProvider.future), 3);
    expect(await covers.read(keptCoversProvider.future), hasLength(1));

    // read once and not listened to, as the key does
    await covers.read(clearCoversProvider)();
    expect(await covers.read(coversSizeProvider.future), 0);
    expect(await covers.read(keptCoversProvider.future), isEmpty);
  });

  test('files can only be saved where there is a window for it', () {
    expect(container.read(canSaveFilesProvider), isFalse);
  });
}
