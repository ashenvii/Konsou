import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/detail/franchise_order.dart';
import 'package:konsou/detail/watch_order.dart';

WatchOrderRow _row(
  int id,
  String? start, {
  bool extra = false,
  bool open = false,
  bool notAired = false,
}) => WatchOrderRow(
  malId: id,
  name: 'T$id',
  isExtra: extra,
  isOpenTitle: open,
  isNotAired: notAired,
  startDate: start,
);

List<int> _ids(List<WatchOrderRow> rows) => [for (final row in rows) row.malId];

void main() {
  // release order: B (2009), K (2016, a prequel of B), N (2012, between
  // them), an extra (2010), and a sequel not aired yet
  final order = WatchOrder(
    [
      _row(1, '2009-07-03', open: true),
      _row(9, '2010-01-01', extra: true),
      _row(3, '2012-12-31'),
      _row(2, '2016-01-08'),
      _row(4, null, notAired: true),
    ],
    {
      2: [3],
      3: [1],
      1: [4],
    },
  );

  test('story order follows the confirmed sequels, then the extras', () {
    expect(_ids(orderByStory(order)), [2, 3, 1, 4, 9]);
  });

  test('titles with no confirmed link fall in by release date', () {
    expect(_ids(orderByStory(WatchOrder(order.rows))), [1, 3, 2, 4, 9]);
  });

  test('a loop in the links still places every title once', () {
    final loop = WatchOrder(order.rows, {
      1: [3],
      3: [1],
    });
    expect(_ids(orderByStory(loop)).toSet(), {1, 2, 3, 4, 9});
    expect(orderByStory(loop), hasLength(5));
  });

  test('titles not aired yet go to the end in both orders', () {
    expect(
      _ids(listFranchise(order, by: FranchiseOrder.release, hideExtras: false)),
      [1, 9, 3, 2, 4],
    );
    expect(
      _ids(listFranchise(order, by: FranchiseOrder.story, hideExtras: false)),
      [2, 3, 1, 9, 4],
    );
  });

  test('hide extras leaves them out', () {
    expect(
      _ids(listFranchise(order, by: FranchiseOrder.story, hideExtras: true)),
      [2, 3, 1, 4],
    );
  });

  test('steps back counts each earlier date in the story order', () {
    // 2016 to 2012 to 2009: two steps back
    expect(countStepsBack(order), 2);
    expect(describeStepsBack(2), startsWith('In 2 places'));
    expect(describeStepsBack(1), startsWith('In 1 place '));
    expect(describeStepsBack(0), startsWith('The story order and'));
    expect(describeRelease(2), contains('steps back in 2 places'));
    expect(describeRelease(1), contains('in 1 place.'));
    expect(describeRelease(0), contains('same as the story order'));
  });

  test('next up is the story title after the open one', () {
    expect(findNextUp(order), 4);
    final last = WatchOrder([
      _row(1, '2009', open: true),
      _row(2, '2008', extra: true),
    ]);
    expect(findNextUp(last), isNull);
  });

  test('a story needs two titles', () {
    expect(hasStory(order), isTrue);
    expect(
      hasStory(WatchOrder([_row(1, '2009'), _row(2, '2010', extra: true)])),
      isFalse,
    );
  });
}
