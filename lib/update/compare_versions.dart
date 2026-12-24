/// Whether version [offered] is newer than [current], both like "1.0.2". A
/// version written any other way, a test version included, is never newer.
bool isNewerVersion(String offered, String current) {
  final there = _parse(offered);
  final here = _parse(current);
  if (there == null || here == null) return false;
  for (var i = 0; i < there.length; i++) {
    if (there[i] != here[i]) return there[i] > here[i];
  }
  return false;
}

final _version = RegExp(r'^(\d{1,6})\.(\d{1,6})\.(\d{1,6})$');

List<int>? _parse(String version) {
  final match = _version.firstMatch(version);
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}
