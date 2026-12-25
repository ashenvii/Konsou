import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:konsou/sync/drive_client.dart';
import 'package:konsou/sync/sync_errors.dart';

void main() {
  testWidgets('only the file itself gets two minutes', (tester) async {
    final drive = DriveClient(
      client: MockClient((_) => Completer<Never>().future),
      accessToken: ({refused}) async => 'token',
    );
    final ended = <String>[];
    void listen(String name, Future<void> request) => unawaited(
      request
          .then<void>((_) {})
          .catchError(
            (Object error) => ended.add(name),
            test: (error) => error is DriveUnavailable,
          ),
    );
    listen('find', drive.findFile('record.json'));
    listen('download', drive.downloadFile('id'));
    listen('create', drive.createFile('record.json', '{}'));
    listen('update', drive.updateFile('id', '{}'));

    await tester.pump(const Duration(seconds: 31));
    expect(ended, ['find']);
    await tester.pump(const Duration(seconds: 90));
    expect(ended, unorderedEquals(['find', 'download', 'create', 'update']));
  });
}
