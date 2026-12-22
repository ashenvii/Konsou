import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/fake_google.dart';
import '../support/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late Databases databases;
  late FakeGoogle google;
  late MemoryTokenStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('konsou_sync_account');
    databases = await openDatabases(folder);
    google = FakeGoogle();
    store = MemoryTokenStore();
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  ProviderContainer open({
    bool keys = true,
    Future<void> Function(Uri url)? openBrowser,
  }) {
    final services = Services(
      databases: databases,
      keys: Keys(
        malClientId: '',
        googleClientId: keys ? 'google' : '',
        googleClientSecret: keys ? 'secret' : '',
      ),
      coversFolder: Directory('${folder.path}/covers'),
      client: google.client,
      tokenStore: store,
      openBrowser: openBrowser ?? (_) async {},
    );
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

  void haveTokens() => store.tokens = buildTokens(google);

  String? toast(ProviderContainer container) =>
      container.read(toastHostProvider).shown?.text;

  test('a build with no Google keys has no account', () {
    expect(open(keys: false).read(syncAccountProvider), isNull);
  });

  test('Sync now syncs and says so', () async {
    await addEntry(databases, 'a', malId: 1);
    haveTokens();
    final container = open();
    await container.read(syncAccountProvider.notifier).syncNow();
    expect(google.file('record.json'), isNotNull);
    expect(toast(container), syncedText);
    await until(
      () =>
          container.read(syncAccountProvider)!.status.phase == SyncPhase.synced,
    );
  });

  test('Sync now with Google away says it cannot be reached', () async {
    haveTokens();
    google.driveFailure = 503;
    final container = open();
    container.read(syncAccountProvider);
    await container.read(syncAccountProvider.notifier).syncNow();
    expect(toast(container), googleAwayText);
  });

  test('signing out keeps the file in Drive and the library', () async {
    await addEntry(databases, 'a', malId: 1);
    haveTokens();
    final container = open();
    final account = container.read(syncAccountProvider.notifier);
    await account.syncNow();
    await account.signOut();
    expect(store.tokens, isNull);
    expect(google.file('record.json'), isNotNull);
    expect(await databases.record.select(databases.record.entry).get(), [
      isNotNull,
    ]);
    expect(toast(container), signedOutText);
    await until(
      () => container.read(syncAccountProvider)!.status.phase == SyncPhase.off,
    );
  });

  test('a browser that does not open ends the sign-in with a word', () async {
    final container = open(
      openBrowser: (_) async => throw const FileSystemException('no browser'),
    );
    await container.read(syncAccountProvider.notifier).signIn();
    expect(container.read(syncAccountProvider)!.signingIn, isFalse);
    expect(toast(container), signInFailedText);
  });

  test('an older sign-in that fails does not end the newer one', () async {
    final first = Completer<void>();
    var opens = 0;
    final container = open(
      openBrowser: (_) =>
          ++opens == 1 ? first.future : Completer<void>().future,
    );
    final account = container.read(syncAccountProvider.notifier);
    final older = account.signIn();
    unawaited(account.signIn());
    await until(() => opens == 2);
    first.completeError(const FileSystemException('closed'));
    await older;
    expect(container.read(syncAccountProvider)!.signingIn, isTrue);
    expect(toast(container), isNull);
  });
}
