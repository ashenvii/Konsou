/// Checks that every token in lib/design/tokens.dart is listed, with the same
/// value, in the "Token index" section of notes/design/tokens.md, and the other
/// way round. A token of the palette (lib/design/palette.dart) is written with
/// its value in Dark, then in White: `ground: 111113 | F4F2F3`. The owner
/// approves a token by adding it to that index.
library;

// The value may wrap over several lines, which `dart format` does for long
// ones, so it runs up to the semicolon.
final _declaration = RegExp(
  r'^\s*static const [\w<>]+ (\w+) =\s*([^;]+);',
  multiLine: true,
);

final _ofPalette = RegExp(
  r'^\s*static [\w<>]+ get (\w+) =>\s*palette\.\1;',
  multiLine: true,
);
final _palette = RegExp(
  r'^  static const \w+ = Palette\._\(\n([\s\S]*?)^  \);',
  multiLine: true,
);
final _paletteValue = RegExp(
  r'^    (\w+): ([\s\S]*?),\n(?=    \w+: |$)',
  multiLine: false,
);

/// The names of the tokens that change with the palette.
Set<String> readPaletteNames(String source) => {
  for (final m in _ofPalette.allMatches(source.replaceAll('\r\n', '\n')))
    m.group(1)!,
};

/// Token name to normalized value, read from the Dart source. For the tokens
/// of the palette [source] has to hold the palettes too.
Map<String, String> readDartTokens(String source) {
  final text = source.replaceAll('\r\n', '\n');
  final palettes = [
    for (final m in _palette.allMatches(text)) _readPalette(m.group(1)!),
  ];
  return {
    for (final m in _declaration.allMatches(text))
      m.group(1)!: _normalize(m.group(2)!),
    for (final name in readPaletteNames(text))
      name: _normalize(
        {for (final palette in palettes) palette[name]}.join(' | '),
      ),
  };
}

Map<String, String> _readPalette(String body) {
  final values = <String, String>{};
  var rest = body;
  while (true) {
    final m = _paletteValue.matchAsPrefix(rest);
    if (m == null) return values;
    values[m.group(1)!] = _normalize(m.group(2)!);
    rest = rest.substring(m.end);
  }
}

/// Token name to normalized value, read from the index in tokens.md. Null when
/// the file has no index section.
Map<String, String>? readIndex(String markdown) {
  final lines = markdown.split('\n').map((l) => l.trimRight()).toList();
  final start = lines.indexWhere((l) => l.trim() == '## Token index');
  if (start < 0) return null;
  final index = <String, String>{};
  for (final line in lines.skip(start + 1)) {
    if (line.startsWith('## ')) break;
    final m = RegExp(r'^- (\w+): (.+)$').firstMatch(line);
    if (m != null) index[m.group(1)!] = _normalize(m.group(2)!);
  }
  return index;
}

/// Everything that is out of step between the two. Empty means fine.
List<String> tokenProblems(String dartSource, String markdown) {
  final dart = readDartTokens(dartSource);
  final index = readIndex(markdown);
  if (index == null) {
    return ['tokens.md has no "## Token index" section'];
  }
  final problems = <String>[];
  for (final name in dart.keys) {
    if (!index.containsKey(name)) {
      problems.add('$name is in tokens.dart but not in tokens.md');
    } else if (index[name] != dart[name]) {
      problems.add(
        '$name is ${dart[name]} in tokens.dart but ${index[name]} in tokens.md',
      );
    }
  }
  for (final name in index.keys) {
    if (!dart.containsKey(name)) {
      problems.add('$name is in tokens.md but not in tokens.dart');
    }
  }
  return problems;
}

String _normalize(String value) {
  if (value.contains(' | ')) {
    return value.split(' | ').map(_normalize).join(' | ');
  }
  var v = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  // A fully opaque color is written as its six hex digits in tokens.md. Any
  // other alpha keeps all eight, so a change of alpha is a mismatch.
  final color = RegExp(
    r'^Color\(\s*0x([0-9A-Fa-f]{2})([0-9A-Fa-f]{6}),?\s*\)$',
  );
  final cm = color.firstMatch(v);
  if (cm != null) {
    final alpha = cm.group(1)!.toUpperCase();
    final rgb = cm.group(2)!.toUpperCase();
    return alpha == 'FF' ? rgb : '$alpha$rgb';
  }
  final hex = RegExp(r'^#?([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$').firstMatch(v);
  if (hex != null) return hex.group(1)!.toUpperCase();
  if (v.length >= 2 && (v.startsWith("'") || v.startsWith('"'))) {
    return v.substring(1, v.length - 1);
  }
  if (RegExp(r'^-?\d+\.0$').hasMatch(v)) v = v.substring(0, v.length - 2);
  return v;
}

/// Tokens that nothing in [lib] reads: not as `Class.name`, or `palette.name`
/// for one of the palette, outside the file that declares it, and not by bare name inside it. [lib] maps a path to its
/// source and holds the token files too.
List<String> unusedTokens(Map<String, String> lib) {
  final code = {
    for (final MapEntry(key: path, value: source) in lib.entries)
      path: source.replaceAll(RegExp(r'//.*'), ''),
  };
  final problems = <String>[];
  for (final MapEntry(key: path, value: source) in code.entries) {
    final owner = RegExp(r'abstract final class (\w+)').firstMatch(source);
    if (owner == null) continue;
    final ofPalette = readPaletteNames(source);
    for (final name in readDartTokens(source).keys) {
      // a token of the palette has its name twice in its own line
      final inside =
          RegExp('\\b$name\\b')
              .allMatches(source.replaceAll('palette.$name;', ''))
              .length >
          1;
      final outside = code.entries.any(
        (other) =>
            other.key != path &&
            RegExp(
              '\\b(${owner.group(1)}${ofPalette.contains(name) ? '|_?palette' : ''})'
              '\\.$name\\b',
            ).hasMatch(other.value),
      );
      final used = inside || outside;
      if (!used) {
        problems.add('$name in $path is read by nothing; remove it or use it');
      }
    }
  }
  return problems;
}
