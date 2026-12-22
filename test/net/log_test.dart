import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/net/log.dart';

void main() {
  late Directory folder;
  final separator = Platform.pathSeparator;

  File named(String name) =>
      File('${folder.path}${separator}logs$separator$name');
  List<String> latestLines() => named('latest.log').readAsLinesSync();

  setUp(() {
    folder = Directory.systemTemp.createTempSync('konsou_log_');
  });

  tearDown(() async {
    await closeLog();
    folder.deleteSync(recursive: true);
  });

  test('a line is time, level, tag, message', () async {
    await openLog(folder);
    log('mal', 'status 429');
    await closeLog();
    expect(
      latestLines().single,
      matches(RegExp(r'^\d\d:\d\d:\d\d\.\d{3} INFO    mal status 429$')),
    );
  });

  test('the log can be read while it is open', () async {
    await openLog(folder, header: ['Konsou 1.0.0+1']);
    log('app', 'start');
    final text = await readLog();
    expect(text, startsWith('Konsou 1.0.0+1'));
    expect(text, contains('app start'));
  });

  test('the header sits on top of the file', () async {
    await openLog(folder, header: ['Konsou 1.0.0+1', 'system: test', '']);
    log('app', 'start');
    await closeLog();
    final lines = latestLines();
    expect(lines.take(3), ['Konsou 1.0.0+1', 'system: test', '']);
    expect(lines[3], endsWith('app start'));
  });

  test('earlier runs move up one name and the oldest goes', () async {
    for (var run = 1; run <= logRunsKept + 1; run++) {
      await openLog(folder);
      log('app', 'run $run');
      await closeLog();
    }
    expect(latestLines().single, endsWith('run 6'));
    expect(named('previous.log').readAsStringSync(), contains('run 5'));
    expect(named('previous-2.log').readAsStringSync(), contains('run 4'));
    expect(named('previous-3.log').readAsStringSync(), contains('run 3'));
    expect(named('previous-4.log').readAsStringSync(), contains('run 2'));
    expect(named('previous-5.log').existsSync(), isFalse);
  });

  test('nothing is written before the log is opened', () async {
    log('app', 'too early');
    await openLog(folder);
    await closeLog();
    expect(named('latest.log').readAsStringSync(), isEmpty);
  });

  test(
    'an error carries its error, its stack and the latest actions',
    () async {
      await openLog(folder);
      for (var press = 1; press <= actionsUnderError + 2; press++) {
        log(actionTag, 'press $press');
      }
      logError(
        'library',
        'could not save',
        StateError('disk full'),
        StackTrace.current,
      );
      await closeLog();
      final text = named('latest.log').readAsStringSync();
      expect(text, contains('SEVERE  library could not save'));
      expect(text, contains('  StateError: Bad state: disk full'));
      expect(text, contains('  last actions:'));
      final underError = text.split('  last actions:').last;
      expect(underError, contains('press ${actionsUnderError + 2}'));
      expect(underError, contains('press 3'));
      expect(underError, isNot(contains('press 2\n')));
    },
  );

  group('scrubLogText', () {
    test('cuts the statement and its values', () {
      final out = scrubLogText(
        'SqliteException(1): no such column, SQL logic error '
        '(Causing statement: SELECT * FROM e WHERE t = ?, parameters: Naruto)',
      );
      expect(out, isNot(contains('Naruto')));
      expect(out, isNot(contains('SELECT')));
      expect(out, startsWith('SqliteException(1): no such column'));
    });

    test('hides quoted text', () {
      expect(
        scrubLogText('bad "Steins;Gate" and \'Cowboy Bebop\''),
        'bad <text> and <text>',
      );
    });

    test('a link keeps its address but not its query', () {
      expect(
        scrubLogText(
          'failed https://api.example.com/v2/anime?q=Bleach&x=1 now',
        ),
        'failed https://api.example.com/v2/anime now',
      );
    });

    test('hides credentials', () {
      final out = scrubLogText('Bearer abc123 and token=zzz and key: k1');
      expect(out, isNot(contains('abc123')));
      expect(out, isNot(contains('zzz')));
      expect(out, isNot(contains('k1')));
    });

    test('hides the user folder name in both slash styles', () {
      expect(
        scrubLogText(r'C:\Users\Jane Doe\app and file:///C:/Users/Jane/app'),
        r'C:\Users\<user>\app and file:///C:/Users/<user>/app',
      );
      expect(scrubLogText('/home/jane/app'), '/home/<user>/app');
    });

    test('cuts a long line', () {
      expect(scrubLogText('a' * 1000).length, 300);
    });
  });

  test('an error in the file shows its type, not its quoted text', () async {
    await openLog(folder);
    logError('library', 'could not save', StateError('bad "Naruto" row'));
    await closeLog();
    final text = named('latest.log').readAsStringSync();
    expect(text, contains('StateError: Bad state: bad <text> row'));
    expect(text, isNot(contains('Naruto')));
  });

  test('an error in the file has its message scrubbed too', () async {
    await openLog(folder);
    logError('flutter', 'while building Text("Naruto")', StateError('late'));
    await closeLog();
    final text = named('latest.log').readAsStringSync();
    expect(text, contains('SEVERE  flutter while building Text(<text>)'));
    expect(text, isNot(contains('Naruto')));
  });

  test('a warning has no actions under it', () async {
    await openLog(folder);
    log(actionTag, 'press 1');
    logWarning('sync', 'drive slow');
    await closeLog();
    expect(
      named('latest.log').readAsStringSync(),
      isNot(contains('last actions')),
    );
  });
}
