import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/data/databases.dart';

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

  test('without a cover store there is no size', () async {
    expect(await container.read(coversSizeProvider.future), isNull);
  });

  test('files can only be saved where there is a window for it', () {
    expect(container.read(canSaveFilesProvider), isFalse);
  });
}
