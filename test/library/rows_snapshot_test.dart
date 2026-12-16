import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/library_row.dart';

import '../support/library_rows.dart';

LibraryRow row(String id, {int episodes = 1}) =>
    buildRow(id, name: 'T', episodesWatched: episodes, addedAt: 1);

void main() {
  test('snapshots of the same rows are equal, so a reload changes nothing', () {
    expect(
      RowsSnapshot([row('a'), row('b')]),
      RowsSnapshot([row('a'), row('b')]),
    );
  });

  test('a changed row, or a different count, makes a different snapshot', () {
    expect(
      RowsSnapshot([row('a')]) == RowsSnapshot([row('a', episodes: 2)]),
      isFalse,
    );
    expect(
      RowsSnapshot([row('a')]) == RowsSnapshot([row('a'), row('b')]),
      isFalse,
    );
    expect(const RowsSnapshot(null) == RowsSnapshot([row('a')]), isFalse);
  });
}
