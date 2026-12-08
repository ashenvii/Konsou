/// Rules from notes/research/semantics-under-motion.md that a script can see.
/// A modal must hide the page behind it from the semantics tree, through the
/// one place every dim is made, and a decorative copy of a card must stay out
/// of the tree. The tree itself is checked by test/components/page_dim_semantics_test.dart.
library;

const _pageDim = 'lib/components/page_dim.dart';

/// Problems found in [files], a map of path (forward slashes) to source.
List<String> semanticsProblems(Map<String, String> files) {
  final problems = <String>[];

  final dim = files[_pageDim];
  if (dim == null) {
    problems.add('$_pageDim not found');
  } else if (!dim.contains('BlockSemantics(')) {
    problems.add(
      '$_pageDim must wrap the dim in BlockSemantics, so a screen reader '
      'cannot reach the page behind a modal',
    );
  }

  for (final MapEntry(key: path, value: source) in files.entries) {
    if (path != _pageDim && source.contains('Tokens.dimAlpha')) {
      problems.add(
        '$path makes its own dim; use PageDim, which blocks the page behind',
      );
    }
    // a card copy drawn over the dim is decoration, not a second row
    for (final m in RegExp(r'HeroMode\(\s*enabled: false').allMatches(source)) {
      final before = source.substring(
        m.start < 200 ? 0 : m.start - 200,
        m.start,
      );
      if (!before.contains('ExcludeSemantics(')) {
        problems.add(
          '$path: a card copy (HeroMode enabled: false) must sit inside '
          'ExcludeSemantics, or a screen reader meets the same row twice',
        );
      }
    }
  }
  return problems;
}
