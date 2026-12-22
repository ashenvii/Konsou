/// A result kept until what it was worked out from changes, so a rebuild for
/// something else does not sort or count every row again.
class KeptResult<T> {
  Object? _from;
  late T _result;

  /// The kept result, worked out again when [from] is not equal to the last
  /// one. Give every input in a record; a list counts as the same only when
  /// it is the same list.
  T read(Object from, T Function() workOut) {
    if (from != _from) {
      _result = workOut();
      _from = from;
    }
    return _result;
  }
}
