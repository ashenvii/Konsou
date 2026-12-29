/// The never-do rules from notes/research/flutter-performance-and-motion.md
/// (section 6) that a script can see, short form in notes/RULES.md. Each
/// layer-making widget is allowed only where the app already uses it, each
/// with a measurement behind it; a new one needs a measurement, then a line in
/// the allowlist below.
library;

/// Rule, the pattern that breaks it, and the files allowed to (path, forward
/// slashes). An empty list means nowhere.
final _rules = <(String, RegExp, Set<String>)>[
  (
    'Opacity makes a layer; fade with FadeTransition or an alpha on the paint',
    RegExp(r'(?<![\w.])Opacity\('),
    {
      'lib/components/app_menu.dart',
      'lib/components/flap.dart',
      'lib/components/star_rating.dart',
      'lib/screens/detail/jump_bar.dart',
      'lib/screens/detail/music_part.dart',
    },
  ),
  (
    'BackdropFilter blurs what is under it; share one capture, never stack',
    RegExp(r'\bBackdropFilter\('),
    {'lib/components/bar_glass.dart', 'lib/screens/detail/jump_bar.dart'},
  ),
  (
    'ColorFiltered and ShaderMask make a layer over their whole subtree',
    RegExp(r'\b(ColorFiltered|ShaderMask)\('),
    {'lib/app/lit_cover.dart', 'lib/screens/detail/section_names.dart'},
  ),
  (
    'a shader is built once and kept, never per paint',
    RegExp(r'\.createShader\('),
    {},
  ),
  (
    'a blur keeps its strength; fade how much of it shows',
    RegExp(r'\bsigma[XY]:[^,]*\*'),
    // drawn once into a picture
    {'lib/components/soft_picture.dart'},
  ),
  (
    'shouldRepaint must compare, never answer true',
    RegExp(r'shouldRepaint\([^)]*\)\s*(=>|\{\s*return)\s*true'),
    {},
  ),
  (
    'a long list is built lazily, never ListView(children:)',
    RegExp(r'\bListView\(\s*(shrinkWrap|children)'),
    {},
  ),
  (
    'no frame time or refresh rate in code; motion runs on elapsed time',
    RegExp(r'\b16\.7\b|\b1\s*/\s*60\b|\b1000\s*/\s*60\b'),
    {},
  ),
];

/// Problems found in [files], a map of path (forward slashes) to source.
List<String> motionProblems(Map<String, String> files) {
  final problems = <String>[];
  for (final MapEntry(key: path, value: source) in files.entries) {
    final lines = source.split('\n');
    for (final (rule, pattern, allowed) in _rules) {
      if (allowed.contains(path)) continue;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        if (pattern.hasMatch(lines[i])) {
          problems.add('$path:${i + 1}: $rule');
        }
      }
    }
  }
  return problems;
}
