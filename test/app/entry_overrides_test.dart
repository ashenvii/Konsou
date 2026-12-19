import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/library/entry_status.dart';

void main() {
  test('a later press is not cleared by the settle of an earlier one', () {
    final container = ProviderContainer.test();
    final overrides = container.read(entryOverridesProvider.notifier);
    final first = overrides.set('a', EntryStatus.watching, 3);
    overrides.set('a', EntryStatus.watching, 4);
    overrides.clear('a', serial: first);
    expect(container.read(entryOverridesProvider)['a']?.episodes, 4);
    overrides.clear('a');
    expect(container.read(entryOverridesProvider), isEmpty);
  });
}
