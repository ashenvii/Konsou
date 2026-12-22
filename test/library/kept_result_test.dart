import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/kept_result.dart';

void main() {
  test('is worked out again only when an input changes', () {
    final kept = KeptResult<int?>();
    var runs = 0;
    int? read(List<int> rows, String tab) => kept.read((rows, tab), () {
      runs++;
      return rows.isEmpty ? null : rows.length;
    });
    final rows = [1, 2];

    expect((read(rows, 'all'), read(rows, 'all'), runs), (2, 2, 1));
    expect((read(rows, 'watching'), runs), (2, 2));
    // another list with the same items is another input
    expect((read([1, 2], 'watching'), runs), (2, 3));

    // nothing is a result too
    final none = <int>[];
    expect((read(none, 'all'), read(none, 'all'), runs), (null, null, 4));
  });
}
