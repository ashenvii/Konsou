import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/update/app_updater.dart';

import 'fake_google.dart';

/// Services over [databases] for tests. MAL answers through [client] and its
/// requests do not wait for each other; Google is off. An empty [malClientId]
/// turns MAL off too.
Services buildServices(
  Databases databases,
  Directory folder, {
  required http.Client client,
  String malClientId = 'mal',
  RequestGate? gate,
  AppUpdater? updater,
}) => Services(
  databases: databases,
  keys: Keys(
    malClientId: malClientId,
    googleClientId: '',
    googleClientSecret: '',
  ),
  coversFolder: Directory('${folder.path}/covers'),
  client: client,
  tokenStore: MemoryTokenStore(),
  openBrowser: (_) async {},
  gate: gate ?? RequestGate(gap: Duration.zero),
  updater: updater,
);

/// Services over [databases] with MAL and Google off: nothing is fetched, so
/// only the test's own writes change what is shown.
Services buildOfflineServices(Databases databases, Directory folder) =>
    buildServices(
      databases,
      folder,
      client: MockClient((_) async => http.Response('', 404)),
      malClientId: '',
    );

/// A container on [services] with no covers, both ended after the test.
ProviderContainer openContainer(Services services) {
  final container = ProviderContainer(
    overrides: [
      servicesProvider.overrideWithValue(services),
      coverStoreProvider.overrideWithValue(null),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await services.stop();
  });
  return container;
}

/// A container on new databases whose entry table is moved aside, so the
/// shown entry map is up but could not read the saved entries. Closed and
/// deleted after the test.
Future<ProviderContainer> openUnreadMap(WidgetTester tester) async {
  final folder = Directory.systemTemp.createTempSync('konsou_unread_map');
  final databases = (await tester.runAsync(() => openDatabases(folder)))!;
  addTearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });
  final container = ProviderContainer.test(
    overrides: [
      coverStoreProvider.overrideWithValue(null),
      servicesProvider.overrideWithValue(
        buildOfflineServices(databases, folder),
      ),
    ],
  );
  // the map's read runs on the files, and fails
  final map = await tester.runAsync(() async {
    await databases.record.customStatement(
      'ALTER TABLE entry RENAME TO entry_away',
    );
    return container.read(shownEntryProvider.future);
  });
  expect(map!.read, isFalse);
  return container;
}

/// Waits for [done] to hold, as reads of real files take real time.
Future<void> until(bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(done(), isTrue);
}
