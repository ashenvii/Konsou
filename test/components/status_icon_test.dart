import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/status_icon.dart';
import 'package:konsou/library/entry_status.dart';

void main() {
  test('every status has its own icon', () {
    final icons = {
      for (final status in EntryStatus.values) getStatusIcon(status),
    };
    expect(icons, hasLength(EntryStatus.values.length));
  });
}
