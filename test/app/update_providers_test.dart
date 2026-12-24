import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/app/update_providers.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:konsou/update/app_updater.dart';
import 'package:konsou/update/latest_release.dart';

import '../support/sign_release.dart';
import '../support/test_services.dart';

void main() {
  late Directory folder;
  late Databases databases;
  late Services services;
  late ProviderContainer container;
  late List<String> done;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_update');
    databases = await openDatabases(folder);
    done = [];
    final signer = await TestSigner.create();
    const bytes = [1, 2, 3];
    final feed = jsonEncode({
      'version': '1.0.1',
      'platforms': {
        'windows-x86_64-nsis': {
          'url': 'https://github.com/a.exe',
          'signature': await signer.sign(bytes, formatInstallerName('1.0.1')),
        },
      },
    });
    services = buildServices(
      databases,
      folder,
      client: MockClient((_) async => http.Response('', 404)),
      malClientId: '',
      updater: AppUpdater(
        client: MockClient(
          (request) async => request.url == latestReleaseUrl
              ? http.Response(feed, 200)
              : http.Response.bytes(bytes, 200),
        ),
        folder: Directory('${folder.path}/updates'),
        version: '1.0.0',
        publicKey: signer.publicKey,
        startInstaller: (_, arguments) async {
          final copies = await listLocalCopies(folder);
          done.add('${arguments.join(' ')} after ${copies.first.before?.name}');
        },
      ),
    );
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        closeWindowProvider.overrideWithValue(() async {
          done.add('close');
          await services.stop();
        }),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('a ready version is told once', () async {
    final told = <ToastMessage>[];
    container.listen(toastHostProvider, (_, now) {
      if (now.shown case final shown?) told.add(shown);
    });
    final update = container.read(appUpdateProvider.notifier);
    await update.check();
    await update.check();
    await pumpEventQueue();
    expect(told.single.text, formatUpdateReady('1.0.1').text);
    expect(told.single.opensSettings, isTrue);
    container.read(toastHostProvider.notifier).dismiss();
    await services.stop();
  });

  test('closing saves a copy of the list, then installs', () async {
    await container.read(appUpdateProvider.notifier).check();
    await services.stop();
    expect(done, ['/S /UPDATE after update']);
  });

  test('a list that cannot be saved first keeps Konsou open', () async {
    final update = container.read(appUpdateProvider.notifier);
    await update.check();
    // a file where the folder of the copies belongs
    File('${folder.path}/copies').writeAsStringSync('');
    await update.restart();
    expect(done, isEmpty);
    expect(
      container.read(toastHostProvider).shown?.text,
      cannotRestartToast.text,
    );
    container.read(toastHostProvider.notifier).dismiss();
  });

  test('restart closes the usual way and opens Konsou again', () async {
    final update = container.read(appUpdateProvider.notifier);
    await update.restart();
    expect(done, isEmpty);
    await update.check();
    await update.restart();
    expect(done, ['close', '/S /UPDATE /R after update']);
    container.read(toastHostProvider.notifier).dismiss();
  });
}
