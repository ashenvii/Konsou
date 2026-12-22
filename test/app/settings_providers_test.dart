import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/backup/delete_library.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/edit_clock.dart';
import 'package:konsou/library/load_library.dart';
import 'package:konsou/library/title_language.dart';
import 'package:konsou/sync/local_record.dart';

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
    )..listen(streamer, (_, _) {});
    addTearDown(container.dispose);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('a switch starts at what was saved', () async {
    await databases.record.writeSetting(streamerModeKey, 'true', 1);
    container.invalidate(streamer);
    expect(container.read(streamer), isFalse);
    await until(() => container.read(streamer));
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

  test('files can only be saved where there is a window for it', () {
    expect(container.read(canSaveFilesProvider), isFalse);
  });
}
