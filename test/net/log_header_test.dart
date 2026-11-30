import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/net/log_header.dart';

void main() {
  test('the header names the app, the system and the start', () {
    final lines = logHeader(
      version: '1.0.0+1',
      system: 'Windows 11',
      start: DateTime.utc(2026, 11, 30, 14, 5),
    );
    expect(lines, [
      'Konsou 1.0.0+1',
      'system: Windows 11',
      'started: 2026-11-30T14:05:00.000Z',
      '',
    ]);
  });
}
