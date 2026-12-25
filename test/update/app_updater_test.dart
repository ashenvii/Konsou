import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/update/app_updater.dart';
import 'package:konsou/update/check_signature.dart';
import 'package:konsou/update/latest_release.dart';

import '../support/sign_release.dart';

void main() {
  final bytes = List.generate(90000, (i) => i % 253);
  final now = DateTime(2026, 12, 24, 18);
  late Directory folder;
  late TestSigner signer;
  late List<List<String>> started;
  var downloads = 0;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_updater');
    signer = await TestSigner.create();
    started = [];
    downloads = 0;
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<String> writeFeed(String version, {String? url}) async => jsonEncode({
    'version': version,
    'platforms': {
      'windows-x86_64-nsis': {
        'url': url ?? 'https://github.com/$version.exe',
        'signature': await signer.sign(bytes, formatInstallerName(version)),
      },
    },
  });

  AppUpdater build(
    FutureOr<http.Response> Function() feed, {
    List<int>? sent,
    int installerStatus = 200,
  }) {
    final updater = AppUpdater(
      client: MockClient((request) async {
        if (request.url == latestReleaseUrl) return feed();
        downloads++;
        return http.Response.bytes(sent ?? bytes, installerStatus);
      }),
      folder: Directory('${folder.path}/updates'),
      version: '1.0.0',
      publicKey: signer.publicKey,
      startInstaller: (file, arguments) async {
        expect(file.readAsBytesSync(), bytes);
        started.add([file.uri.pathSegments.last, ...arguments]);
      },
      now: () => now,
    );
    addTearDown(updater.dispose);
    return updater;
  }

  AppUpdater buildFor(String feed, {List<int>? sent, int status = 200}) =>
      build(
        () => http.Response(feed, 200),
        sent: sent,
        installerStatus: status,
      );

  List<String> kept() {
    final updates = Directory('${folder.path}/updates');
    if (!updates.existsSync()) return [];
    return [for (final f in updates.listSync()) f.uri.pathSegments.last];
  }

  test('a newer version is fetched and goes in as Konsou closes', () async {
    final updater = buildFor(await writeFeed('1.0.1'));
    final phases = <UpdatePhase>[];
    updater.statuses.listen((status) => phases.add(status.phase));
    await updater.check();
    await pumpEventQueue();
    expect(phases, [
      UpdatePhase.checking,
      UpdatePhase.downloading,
      UpdatePhase.ready,
    ]);
    expect(updater.status.version, '1.0.1');
    expect(updater.status.checkedAt, now);
    expect(started, isEmpty);
    expect(updater.installsOnClose, isTrue);

    await updater.installOnClose();
    expect(started, [
      ['Konsou_1.0.1_x64-setup.exe', '/S', '/UPDATE'],
    ]);
  });

  test('a restart opens Konsou again after it', () async {
    final updater = buildFor(await writeFeed('1.0.1'));
    await updater.check();
    expect(await updater.prepareRestart(), isTrue);
    await updater.installOnClose();
    expect(started.single, contains('/R'));
  });

  test('the same or an older version is left alone', () async {
    for (final version in ['1.0.0', '0.7.0']) {
      final updater = buildFor(await writeFeed(version));
      await updater.check();
      expect(updater.status.phase, UpdatePhase.idle);
      expect(updater.installsOnClose, isFalse);
      await updater.installOnClose();
    }
    expect(downloads, 0);
    expect(started, isEmpty);
  });

  test('a changed installer is refused and not kept', () async {
    final updater = buildFor(
      await writeFeed('1.0.1'),
      sent: [...bytes]..[5000] ^= 1,
    );
    await updater.check();
    expect(updater.status.phase, UpdatePhase.failed);
    expect(updater.installsOnClose, isFalse);
    expect(kept(), isEmpty);
  });

  test('a cut off download is refused and not kept', () async {
    final updater = buildFor(
      await writeFeed('1.0.1'),
      sent: bytes.sublist(0, 40000),
    );
    await updater.check();
    expect(updater.status.phase, UpdatePhase.failed);
    expect(kept(), isEmpty);
  });

  test('no connection, a missing page and a broken feed only fail', () async {
    final offline = build(() => throw const SocketException('offline'));
    await offline.check();
    expect(offline.status.phase, UpdatePhase.failed);

    final missing = build(() => http.Response('', 404));
    await missing.check();
    expect(missing.status.phase, UpdatePhase.failed);

    final gone = buildFor(await writeFeed('1.0.1'), status: 404);
    await gone.check();
    expect(gone.status.phase, UpdatePhase.failed);

    for (final feed in ['<html>', '[]', '{"version":"2.0.0"}']) {
      final updater = buildFor(feed);
      await updater.check();
      expect(updater.installsOnClose, isFalse, reason: feed);
    }
  });

  test('an address that is not https is not used', () async {
    final updater = buildFor(
      await writeFeed('1.0.1', url: 'http://github.com/a.exe'),
    );
    await updater.check();
    expect(downloads, 0);
  });

  test('one already fetched is not fetched again', () async {
    final feed = await writeFeed('1.0.1');
    await buildFor(feed).check();
    final next = buildFor(feed);
    await next.check();
    expect(next.status.phase, UpdatePhase.ready);
    expect(downloads, 1);
  });

  test('an installer that is in goes at the next look', () async {
    File('${folder.path}/updates/${formatInstallerName('1.0.0')}')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    final updater = buildFor(await writeFeed('1.0.0'));
    await updater.check();
    expect(updater.status.phase, UpdatePhase.idle);
    expect(kept(), isEmpty);
  });

  test('a file changed on the disk is never run', () async {
    final updater = buildFor(await writeFeed('1.0.1'));
    await updater.check();
    File('${folder.path}/updates/${kept().single}').writeAsBytesSync([1, 2]);
    await expectLater(
      updater.installOnClose(),
      throwsA(isA<SignatureRefused>()),
    );
    expect(started, isEmpty);

    // a restart fetches it again instead of closing
    expect(await updater.prepareRestart(), isFalse);
    await updater.check();
    expect(downloads, 2);
    expect(await updater.prepareRestart(), isTrue);
  });

  test('a ready version stays ready while offline, and gives way to a newer '
      'one', () async {
    var answer = await writeFeed('1.0.1');
    var offline = false;
    final updater = build(
      () => offline
          ? throw const SocketException('offline')
          : http.Response(answer, 200),
    );
    await updater.check();
    offline = true;
    await updater.check();
    expect(updater.status.phase, UpdatePhase.ready);

    offline = false;
    answer = await writeFeed('1.0.2');
    await updater.check();
    expect(updater.status.version, '1.0.2');
    // the older one goes at the next look
    await updater.check();
    await updater.installOnClose();
    expect(started.single.first, 'Konsou_1.0.2_x64-setup.exe');
  });

  test('two looks at once are one', () async {
    final feed = await writeFeed('1.0.1');
    final updater = buildFor(feed);
    await Future.wait([updater.check(), updater.check()]);
    expect(downloads, 1);
  });
}
