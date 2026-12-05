import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';

LibraryRow row(String id) => LibraryRow(
  current: LibraryEntry(
    entryId: id,
    name: id,
    status: EntryStatus.watching,
    episodesWatched: 2,
    addedAt: 1,
    changedAt: 1,
  ),
  entryIds: [id],
  addedAt: 1,
  changedAt: 1,
);

void main() {
  test('a patch shows on its row and on no other', () {
    final shown = withPatches(
      [row('a'), row('b')],
      {'b': const EntryPatch(EntryStatus.completed, 12, 1)},
    );
    expect(shown[0].episodesWatched, 2);
    expect(shown[1].status, EntryStatus.completed);
    expect(shown[1].episodesWatched, 12);
  });

  test('no patches leave the rows as they are', () {
    final rows = [row('a')];
    expect(identical(withPatches(rows, {}), rows), isTrue);
  });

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
