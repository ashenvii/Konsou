import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/update/compare_versions.dart';

void main() {
  test('only a higher version is newer', () {
    expect(isNewerVersion('1.0.1', '1.0.0'), isTrue);
    expect(isNewerVersion('1.10.0', '1.9.9'), isTrue);
    expect(isNewerVersion('2.0.0', '1.9.9'), isTrue);
    expect(isNewerVersion('1.0.0', '1.0.0'), isFalse);
    expect(isNewerVersion('0.7.0', '1.0.0'), isFalse);
    expect(isNewerVersion('1.0.9', '1.1.0'), isFalse);
  });

  test('a version written another way is never newer', () {
    for (final odd in ['2.0', 'v2.0.0', '2.0.0-beta', '', '2.0.0.1']) {
      expect(isNewerVersion(odd, '1.0.0'), isFalse, reason: odd);
    }
  });
}
