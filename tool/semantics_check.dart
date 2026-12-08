/// Rules from notes/research/semantics-under-motion.md that a script can see.
/// A dim is made in one place, which can hide the page behind it from the
/// semantics tree, but only for a layer that is an overlay of its own: a block
/// inside an OverlayPortal popover leaves the popover's nodes without a parent
/// in the update sent to the engine, and Windows refuses it. A decorative copy
/// of a card must stay out of the tree. The tree itself is checked by
/// test/components/page_dim_semantics_test.dart and the spy tests
/// (quick_panel_semantics_test.dart, quick_search_layer_test.dart).
library;

const _pageDim = 'lib/components/page_dim.dart';

/// Where a PageDim may block the page behind it: a layer that is not shown
/// through an OverlayPortal, and proved with the spy test.
const _mayBlockPage = {'lib/app/quick_search_layer.dart'};

/// Problems found in [files], a map of path (forward slashes) to source.
List<String> semanticsProblems(Map<String, String> files) {
  final problems = <String>[];

  final dim = files[_pageDim];
  if (dim == null) {
    problems.add('$_pageDim not found');
  } else if (!dim.contains('BlockSemantics(') ||
      !dim.contains('blocksSemantics')) {
    problems.add(
      '$_pageDim must offer blocksSemantics through BlockSemantics, so a '
      'layer can hide the page from a screen reader',
    );
  }

  for (final MapEntry(key: path, value: source) in files.entries) {
    if (path != _pageDim && source.contains('Tokens.dimAlpha')) {
      problems.add(
        '$path makes its own dim; use PageDim, which blocks the page behind',
      );
    }
    if (!_mayBlockPage.contains(path) &&
        path != _pageDim &&
        source.contains('blocksSemantics: true')) {
      problems.add(
        '$path: blocksSemantics breaks a popover shown through an '
        'OverlayPortal (its nodes lose their parent); see PageDim',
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
