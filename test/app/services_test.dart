import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/load_progress.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/details_database.dart' show FranchiseLink;
import 'package:konsou/data/local_copies.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/sync/sync_record.dart';

import '../support/fake_google.dart';
import '../support/detail_rows.dart';
import '../support/sync_rows.dart';
import '../support/test_services.dart' show until;

const _allKeys = Keys(
  malClientId: 'mal',
  googleClientId: 'google',
  googleClientSecret: 'secret',
);

void main() {
  late Directory folder;
  late Databases databases;
  late FakeGoogle google;
  late MemoryTokenStore store;
  late List<String> asked;
  final built = <Services>[];

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_services_test');
    databases = await openDatabases(folder);
    google = FakeGoogle();
    store = MemoryTokenStore();
    asked = [];
  });

  tearDown(() async {
    // a test ends on what it waited for, with the rest of a run still at the
    // databases
    for (final services in built) {
      await services.stop();
    }
    built.clear();
    for (var turn = 0; turn < 5; turn++) {
      await databases.record.customSelect('SELECT 1').get();
      await databases.details.customSelect('SELECT 1').get();
    }
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  void signIn() => store.tokens = buildTokens(google);

  http.Client routed({void Function()? onMal}) =>
      _RoutedClient(google.client, asked, onMal: onMal);

  Services build(Keys keys, {void Function()? onMal}) {
    final services = Services(
      databases: databases,
      keys: keys,
      coversFolder: Directory('${folder.path}/covers'),
      client: routed(onMal: onMal),
      tokenStore: store,
      openBrowser: (_) async {},
      gate: RequestGate(wait: (_) async {}),
    );
    built.add(services);
    return services;
  }

  test('syncs first, then fetches details', () async {
    await addEntry(databases, 'a', malId: 1);
    signIn();
    final services = build(_allKeys);
    await services.start();
    final firstMal = asked.indexWhere((line) => line.startsWith('mal'));
    expect(asked.first, 'google');
    expect(asked.lastIndexOf('google'), lessThan(firstMal));
    expect(asked, contains('mal 1'));
    expect(google.file('record.json'), isNotNull);
  });

  test('without a saved sign-in it fetches details and never syncs', () async {
    await addEntry(databases, 'a', malId: 1);
    await build(_allKeys).start();
    expect(asked, ['mal 1']);
  });

  test('without a MAL id it syncs and asks MAL nothing', () async {
    await addEntry(databases, 'a', malId: 1);
    signIn();
    await build(
      const Keys(
        malClientId: '',
        googleClientId: 'google',
        googleClientSecret: 'secret',
      ),
    ).start();
    expect(asked.where((line) => line.startsWith('mal')), isEmpty);
    expect(google.file('record.json'), isNotNull);
  });

  test('without a Google id it never touches Google', () async {
    await addEntry(databases, 'a', malId: 1);
    signIn();
    final services = build(
      const Keys(
        malClientId: 'mal',
        googleClientId: '',
        googleClientSecret: '',
      ),
    );
    await services.start();
    expect(asked, ['mal 1']);
    expect(services.sync, isNull);
  });

  Future<void> addDetailWithCover(int malId) => addDetail(
    databases,
    malId,
    '{"num_scoring_users": 0, "studios": [], "num_list_users": 1, "related_anime": [], '
    '"main_picture": {"medium": '
    '"https://cdn.myanimelist.net/images/anime/1/$malId.webp"}}',
  );

  test('details come first, then covers', () async {
    await addEntry(databases, 'a', malId: 1);
    await addEntry(databases, 'b', malId: 2);
    await addDetailWithCover(2);
    await build(_allKeys).start();
    expect(asked, ['mal 1', 'cover 2.webp']);
  });

  test(
    'stop during the trickle leaves the covers and the scan alone',
    () async {
      await addEntry(databases, 'a', malId: 1);
      await addEntry(databases, 'b', malId: 2);
      await addDetailWithCover(2);
      late Services services;
      services = build(_allKeys, onMal: () => services.stop());
      await services.start();
      expect(asked, ['mal 1']);
    },
  );

  test('screens hear about saved covers and fresh data', () async {
    await addEntry(databases, 'a', malId: 1);
    await addDetailWithCover(1);
    final services = build(_allKeys);
    final covers = <int>[];
    var changes = 0;
    services.coverSaved.listen(covers.add);
    services.dataChanged.listen((_) => changes++);
    await services.start();
    await Future<void>.delayed(Duration.zero);
    expect(covers, [1]);
    // after sync and at the end of the chain
    expect(changes, greaterThanOrEqualTo(2));
  });

  test('a title missed while offline is fetched on the next retry', () async {
    await addEntry(databases, 'a', malId: 1);
    var offline = true;
    final services = build(
      _allKeys,
      onMal: () {
        if (offline) throw const SocketException('no network');
      },
    );
    await services.start();
    expect(asked, ['mal 1']);
    expect(services.progress, const LoadProgress());
    offline = false;
    await services.retryLeftBehind();
    expect(asked, ['mal 1', 'mal 1']);
    await services.retryLeftBehind();
    expect(asked, ['mal 1', 'mal 1']);
  });

  test('the wordmark hears what loads, then that it is all in', () async {
    await addEntry(databases, 'a', malId: 1);
    await addEntry(databases, 'b', malId: 2);
    await addDetailWithCover(2);
    final services = build(_allKeys);
    final seen = <LoadProgress>[];
    services.loadProgress.listen(seen.add);
    await services.start();
    await Future<void>.delayed(Duration.zero);
    expect(
      seen.first,
      const LoadProgress(
        job: LoadJob.details,
        details: (done: 1, total: 2),
        covers: (done: 0, total: 1),
      ),
    );
    // the 404 is a gone page, so it no longer counts
    expect(
      seen,
      contains(
        const LoadProgress(
          job: LoadJob.covers,
          details: (done: 1, total: 1),
          covers: (done: 0, total: 1),
        ),
      ),
    );
    expect(seen.last, const LoadProgress(finished: true));
    expect(services.progress, const LoadProgress(finished: true));
  });

  test('with nothing to load the wordmark hears nothing', () async {
    final services = build(_allKeys);
    final seen = <LoadProgress>[];
    services.loadProgress.listen(seen.add);
    await services.start();
    await Future<void>.delayed(Duration.zero);
    expect(seen, isEmpty);
  });

  test('when MAL stops answering the details wait', () async {
    await addEntry(databases, 'a', malId: 1);
    final services = build(
      _allKeys,
      onMal: () => throw const SocketException('no network'),
    );
    final seen = <LoadProgress>[];
    services.loadProgress.listen(seen.add);
    await services.start();
    await Future<void>.delayed(Duration.zero);
    expect(seen.map((progress) => progress.waiting), contains(isTrue));
  });

  test('a retry with nothing left behind asks nothing', () async {
    await addEntry(databases, 'a', malId: 1);
    final services = build(_allKeys);
    await services.start();
    asked.clear();
    await services.retryLeftBehind();
    expect(asked, isEmpty);
  });

  test('a title that comes in while Konsou is open gets its details', () async {
    signIn();
    final services = build(_allKeys);
    await services.start();
    var pings = 0;
    services.screenDataChanged.listen((_) => pings++);
    asked.clear();

    // another device adds a title, and the user comes back to this one
    google.files.clear();
    google.addFile(
      'record.json',
      SyncRecord(entries: [buildEntry('phone', malId: 7)]).toJson(),
    );
    // whoever starts the sync, here an edit's timer
    await services.sync!.run();
    await until(() => asked.contains('mal 7'));
    expect(pings, 1);
  });

  test('seasons that come in while Konsou is open are put together', () async {
    signIn();
    for (final malId in [7, 8]) {
      await addTitle(
        databases,
        malId,
        '20$malId-01-01',
        relations: [relate(15 - malId, malId == 7 ? 'sequel' : 'prequel')],
      );
    }
    final services = build(_allKeys);
    await services.start();
    google.files.clear();
    google.addFile(
      'record.json',
      SyncRecord(
        entries: [buildEntry('one', malId: 7), buildEntry('two', malId: 8)],
      ).toJson(),
    );
    await services.sync!.run();
    Future<List<FranchiseLink>> links() =>
        databases.details.select(databases.details.franchiseLink).get();
    for (var turn = 0; turn < 200 && (await links()).isEmpty; turn++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect((await links()).map((link) => link.entryId), ['one', 'two']);
  });

  test('coming back saves the copy of a new day', () async {
    await build(_allKeys).comeBack();
    expect(await listLocalCopies(folder), hasLength(1));
  });

  test('coming back to the app tries a lost sync again', () async {
    signIn();
    google.driveFailure = 503;
    final services = build(_allKeys);
    await services.start();
    expect(google.file('record.json'), isNull);
    google.driveFailure = null;
    await services.comeBack();
    expect(google.file('record.json'), isNotNull);
  });

  test('leaving a phone sends up what is not on Drive yet', () async {
    signIn();
    final services = build(_allKeys);
    await services.start();
    await services.syncBeforeLeaving();
    expect(google.uploads, 1);
    await addEntry(databases, 'late');
    await services.syncBeforeLeaving();
    expect(google.file('record.json')!.content, contains('late'));
  });

  test('stop saves which covers were on show', () async {
    await addEntry(databases, 'a', malId: 1);
    await addDetailWithCover(1);
    final services = build(_allKeys);
    await services.start();
    final details = databases.details;
    await details.customStatement('UPDATE cover SET shown_at = 1');
    services.coverStore!.noteShown(1, CoverSize.medium);
    await services.stop();
    final cover = await details.select(details.cover).getSingle();
    expect(cover.shownAt, greaterThan(1));
  });

  test('stop ends the chain and runs the close sync', () async {
    signIn();
    final services = build(_allKeys);
    await services.start();
    await addEntry(databases, 'late');
    await services.stop();
    expect(google.file('record.json')!.content, contains('late'));
  });
}

/// MAL answers go to [asked]; everything else is the fake Google.
class _RoutedClient extends http.BaseClient {
  _RoutedClient(this._google, this._asked, {this.onMal});

  /// Called when a MAL request arrives, to act in the middle of the chain.
  final void Function()? onMal;

  final http.Client _google;
  final List<String> _asked;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.host == 'cdn.myanimelist.net') {
      _asked.add('cover ${request.url.pathSegments.last}');
      return http.StreamedResponse(
        Stream.value(const [1, 2, 3]),
        200,
        headers: {'content-type': 'image/webp'},
      );
    }
    if (request.url.host != 'api.myanimelist.net') {
      _asked.add('google');
      return _google.send(request);
    }
    _asked.add('mal ${request.url.pathSegments.last}');
    onMal?.call();
    return http.StreamedResponse(Stream.value(const []), 404);
  }
}
