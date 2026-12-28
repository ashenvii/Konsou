import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:konsou/sync/drive_sync.dart' show DriveSync;
import 'package:konsou/sync/google_sign_in.dart' show GoogleTokens;
import 'package:konsou/sync/sync_record.dart' show SyncRecord;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/fake_google.dart';
import '../support/sync_rows.dart';
import '../support/test_services.dart';

class _CountingSync implements DriveSync {
  var uses = 0;

  @override
  final status = const SyncStatus(SyncPhase.synced);

  @override
  final statuses = const Stream<SyncStatus>.empty();

  @override
  void noteUse() => uses++;

  @override
  void startLooking() {}

  @override
  void stopLooking() {}

  @override
  Future<void> runBeforeClose() async {}

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
    return openContainer(services);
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
    expect(
      container.read(toastHostProvider).shown!.detail,
      contains('1 title'),
    );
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
    expect(toast(container), googleAwayToast.text);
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
    expect(toast(container), signedOutToast.text);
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
    expect(toast(container), signInFailedToast.text);
  });

  group('a sign-in that finds a list in Drive', () {
    // the test's own web client refuses the page Google sends the browser to
    setUp(() => HttpOverrides.global = null);
    late ProviderContainer container;

    Future<List<String>> readIds() async => [
      for (final entry
          in await databases.record.select(databases.record.entry).get())
        entry.entryId,
    ];

    setUp(() async {
      google.addFile(
        'record.json',
        SyncRecord(
          entries: [buildEntry('pc-1', malId: 1), buildEntry('pc-2', malId: 2)],
        ).toJson(),
      );
    });

    // in a record: a plain future would wait for the answer too
    Future<(Future<void>,)> askOverPhone() async {
      await addEntry(databases, 'phone', malId: 9);
      container = open(openBrowser: sayYesInBrowser);
      final signingIn = container.read(syncAccountProvider.notifier).signIn();
      await until(() => container.read(joinQuestionProvider) != null);
      return (signingIn,);
    }

    test('asks first, and keeps nothing until it is answered', () async {
      final (signingIn,) = await askOverPhone();
      expect(container.read(joinQuestionProvider), (
        here: 1,
        onDrive: 2,
        onBoth: 0,
        removed: 0,
      ));
      expect(store.tokens, isNull);
      expect(await readIds(), ['phone']);

      container.read(joinQuestionProvider.notifier).answer(JoinAnswer.cancel);
      await signingIn;
      expect(store.tokens, isNull);
      expect(await readIds(), ['phone']);
      expect(google.uploads, 0);
      expect(toast(container), signInCancelledToast.text);
    });

    test('a sync meanwhile stays with the account there was', () async {
      store.tokens = GoogleTokens(
        accessToken: 'ended',
        refreshToken: 'refresh-0',
        expiresAt: DateTime.now()
            .add(const Duration(hours: 1))
            .millisecondsSinceEpoch,
        email: 'other@example.com',
      );
      google.refreshAnswer = 400;
      final (signingIn,) = await askOverPhone();
      await container.read(servicesProvider).sync!.run();
      expect(await readIds(), ['phone']);
      expect(google.uploads, 0);

      container.read(joinQuestionProvider.notifier).answer(JoinAnswer.cancel);
      await signingIn;
      expect(store.tokens!.email, 'other@example.com');
    });

    test('puts them together', () async {
      final (signingIn,) = await askOverPhone();
      container.read(joinQuestionProvider.notifier).answer(JoinAnswer.together);
      await signingIn;
      expect(await readIds(), unorderedEquals(['phone', 'pc-1', 'pc-2']));
      expect(store.tokens, isNotNull);
      expect(
        container.read(toastHostProvider).shown!.detail,
        contains('3 titles'),
      );
      // the list as it was can be gone back to
      final copies = await listLocalCopies(folder);
      expect(copies.single.before, ListChange.join);
      expect(copies.single.titles, 1);
    });

    test("or takes Drive's", () async {
      final (signingIn,) = await askOverPhone();
      container
          .read(joinQuestionProvider.notifier)
          .answer(JoinAnswer.takeDrives);
      await signingIn;
      expect(await readIds(), unorderedEquals(['pc-1', 'pc-2']));
      expect((await listLocalCopies(folder)).single.titles, 1);
    });

    group('and old Konsou\'s list, most of it removed since', () {
      setUp(() {
        google
          ..file('record.json')!.content = SyncRecord(
            entries: [buildEntry('pc-1', malId: 1)],
            deletions: [
              for (final id in [21, 22])
                {'entry_id': 'legacy-$id', 'deleted_at': 1793390531001},
            ],
          ).toJson()
          ..addFile('list.json', writeOldList([21, 22]));
      });

      Future<void> signInWith(JoinAnswer answer) async {
        container = open(openBrowser: sayYesInBrowser);
        final signingIn = container.read(syncAccountProvider.notifier).signIn();
        await until(() => container.read(joinQuestionProvider) != null);
        expect(container.read(joinQuestionProvider)!.removed, 2);
        container.read(joinQuestionProvider.notifier).answer(answer);
        await signingIn;
      }

      test('brings it back when wanted', () async {
        await signInWith(JoinAnswer.bringBack);
        expect(
          await readIds(),
          unorderedEquals(['pc-1', 'legacy-21', 'legacy-22']),
        );
        expect(
          container.read(toastHostProvider).shown!.detail,
          contains('3 titles'),
        );
      });

      test('or leaves it out, signed in', () async {
        await signInWith(JoinAnswer.leaveOut);
        expect(await readIds(), ['pc-1']);
        expect(store.tokens, isNotNull);
      });
    });

    test('asks nothing when no title is only here', () async {
      await addEntry(databases, 'phone', malId: 1);
      container = open(openBrowser: sayYesInBrowser);
      container.listen(
        joinQuestionProvider,
        (_, asked) => fail('it asked about $asked'),
      );
      await container.read(syncAccountProvider.notifier).signIn();
      expect(await readIds(), hasLength(2));
    });

    test('asks nothing signing in again to the same account', () async {
      haveTokens();
      await addEntry(databases, 'phone', malId: 9);
      container = open(openBrowser: sayYesInBrowser);
      await container.read(syncAccountProvider.notifier).signIn();
      expect(await readIds(), hasLength(3));
    });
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

  test('a sync that stopped is told once, with the way to Settings', () async {
    haveTokens();
    google
      ..validToken = 'another'
      ..refreshAnswer = 400;
    final container = open();
    final account = container.read(syncAccountProvider.notifier);
    await account.syncNow();
    await until(() => toast(container) != null);
    final shown = container.read(toastHostProvider).shown!;
    expect(shown.text, 'Sync has stopped');
    expect(shown.opensSettings, isTrue);
    container.read(toastHostProvider.notifier).dismiss();
    // as after an edit
    await container.read(servicesProvider).sync!.run();
    await pumpEventQueue();
    expect(toast(container), isNull);
    // asked for by hand it answers
    await account.syncNow();
    await until(() => toast(container) == 'Sync has stopped');
  });

  test('the pointer and the keys tell sync they are used', () async {
    final container = open();
    final sync = _CountingSync();
    container.read(servicesProvider).sync = sync;
    container.read(syncAccountProvider);
    void press(LogicalKeyboardKey key) =>
        HardwareKeyboard.instance.handleKeyEvent(
          KeyDownEvent(
            physicalKey: PhysicalKeyboardKey.keyA,
            logicalKey: key,
            timeStamp: Duration.zero,
          ),
        );
    GestureBinding.instance.pointerRouter.route(const PointerHoverEvent());
    expect(sync.uses, 1);
    press(LogicalKeyboardKey.keyA);
    expect(sync.uses, 2);

    container.dispose();
    GestureBinding.instance.pointerRouter.route(const PointerHoverEvent());
    expect(sync.uses, 2);
    HardwareKeyboard.instance.clearState();
  });

  test('the cloud shows every state of sync', () {
    final container = ProviderContainer(
      overrides: [
        syncAccountProvider.overrideWith(() => _SetAccount(known: false)),
      ],
    );
    addTearDown(container.dispose);
    final account = container.read(syncAccountProvider.notifier) as _SetAccount;
    SyncCue? after(SyncPhase phase) {
      account.show(phase);
      return container.read(syncCloudStateProvider);
    }

    // nothing is claimed before the first look for a sign-in
    expect(container.read(syncCloudStateProvider), isNull);
    expect(after(SyncPhase.syncing), SyncCue.syncing);
    expect(after(SyncPhase.synced), SyncCue.synced);
    expect(after(SyncPhase.waiting), SyncCue.lost);
    // a new try keeps the mark until it works
    expect(after(SyncPhase.syncing), SyncCue.lost);
    expect(after(SyncPhase.stopped), SyncCue.stopped);
    expect(after(SyncPhase.syncing), SyncCue.stopped);
    expect(after(SyncPhase.synced), SyncCue.synced);
    expect(after(SyncPhase.off), SyncCue.off);
  });

  test('a build with no Google sign-in shows the cloud as not connected', () {
    expect(open(keys: false).read(syncCloudStateProvider), SyncCue.off);
  });

  test('the lights go out only while sync has lost its connection', () {
    final container = ProviderContainer(
      overrides: [syncAccountProvider.overrideWith(_SetAccount.new)],
    );
    addTearDown(container.dispose);
    final account = container.read(syncAccountProvider.notifier) as _SetAccount;
    bool litAfter(SyncPhase phase) {
      account.show(phase);
      return container.read(sceneLitProvider);
    }

    // no Google account is nothing to warn about
    expect(container.read(sceneLitProvider), isTrue);
    expect(litAfter(SyncPhase.syncing), isTrue);
    expect(litAfter(SyncPhase.synced), isTrue);
    expect(litAfter(SyncPhase.syncing), isTrue);
    expect(litAfter(SyncPhase.waiting), isFalse);
    // a new try stays dark until it works, or they would blink
    expect(litAfter(SyncPhase.syncing), isFalse);
    expect(litAfter(SyncPhase.synced), isTrue);
    expect(litAfter(SyncPhase.stopped), isFalse);
    expect(litAfter(SyncPhase.off), isTrue);
  });
}

class _SetAccount extends SyncAccount {
  _SetAccount({this.known = true});

  final bool known;

  @override
  SyncAccountState? build() =>
      (status: SyncStatus(SyncPhase.off, isKnown: known), signingIn: false);

  void show(SyncPhase phase) =>
      state = (status: SyncStatus(phase), signingIn: false);
}
