import 'dart:ui';

/// A path from the commands M, L, H, V, C and Z, all with absolute points.
Path buildPath(String commands) {
  final path = Path();
  var x = 0.0;
  var y = 0.0;
  for (final match in RegExp('([MLHVCZ])([^MLHVCZ]*)').allMatches(commands)) {
    final p = [
      for (final number in RegExp(r'-?\d*\.?\d+').allMatches(match[2]!))
        double.parse(number[0]!),
    ];
    switch (match[1]) {
      case 'M':
        path.moveTo(p[0], p[1]);
      case 'L':
        for (var i = 0; i < p.length; i += 2) {
          path.lineTo(p[i], p[i + 1]);
        }
      case 'H':
        path.lineTo(p[0], y);
      case 'V':
        path.lineTo(x, p[0]);
      case 'C':
        for (var i = 0; i < p.length; i += 6) {
          path.cubicTo(p[i], p[i + 1], p[i + 2], p[i + 3], p[i + 4], p[i + 5]);
        }
      case _:
        path.close();
        continue;
    }
    if (match[1] != 'V') x = match[1] == 'H' ? p[0] : p[p.length - 2];
    if (match[1] != 'H') y = p.last;
  }
  return path;
}
