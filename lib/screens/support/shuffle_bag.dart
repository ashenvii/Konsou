import 'dart:math';

/// Gives every item once in a random order, then shuffles them again. A new
/// round never starts with the item the last one ended on.
class ShuffleBag<T> {
  ShuffleBag(Iterable<T> items, {Random? random})
    : _items = items.toList(),
      _random = random ?? Random(),
      assert(items.isNotEmpty);

  final List<T> _items;
  final Random _random;
  final List<T> _round = [];
  T? _last;

  /// The next item. It passes over [not] for now, so what just played is not
  /// drawn again from another bag. [not] keeps its place, also when it is the
  /// last of its round: the next round then begins behind it.
  T draw({T? not}) {
    int find() => _round.indexWhere((item) => item != not && item != _last);
    var next = find();
    if (next < 0) {
      _round.addAll(_items..shuffle(_random));
      next = find();
    }
    return _last = _round.removeAt(next < 0 ? 0 : next);
  }
}
