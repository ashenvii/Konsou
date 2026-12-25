/// Rules from notes/research/semantics-under-motion.md that a script can see.
/// A dim is made in one place, which can hide the page behind it from the
/// semantics tree, but only for a layer that is an overlay of its own: a block
/// inside an OverlayPortal popover leaves the popover's nodes without a parent
/// in the update sent to the engine, and Windows refuses it. A popover that
/// blocks the page is an `AppPopover(ownLayer: true)`, drawn as an entry of
/// the overlay instead of through a portal. A decorative copy
/// of a card must stay out of the tree. The tree itself is checked by
/// test/components/page_dim_semantics_test.dart and the spy tests
/// (quick_panel_semantics_test.dart, quick_search_layer_test.dart).
library;

const _pageDim = 'lib/components/page_dim.dart';

/// The Library's sheets share one dim. A sheet is a popover in a wide window,
/// so the file that gives a popover this dim must give it a layer of its own by
/// the same condition.
const _sheetDimFile = 'lib/screens/library/sheet_dim.dart';
final _sheetDim = RegExp(r'backdrop:\s*(?:(\w+)\s*\?\s*)?buildSheetDim');

/// Where a PageDim may block the page behind it without saying so: a layer
/// that is not shown through an OverlayPortal, proved with the spy test.
const _mayBlockPage = {
  // whoever draws it is checked instead, see _sheetDim
  _sheetDimFile,
  'lib/app/quick_search_layer.dart',
  'lib/app/toast_layer.dart',
  // over its page in a Stack, see phone_frame_test
  'lib/shell/side_menu.dart',
  // a route of its own over the page, see support_screen_test
  'lib/app/panel_page.dart',
  // drawn only through a FadingPortal with ownLayer, see _needOwnLayer
  'lib/components/sheet_layer.dart',
  'lib/components/picture_overlay.dart',
};

/// What is drawn by [_mayBlockPage] files, and so must be shown through a
/// portal that gives it a layer of its own: a file that builds one of these
/// must say `ownLayer: true`.
const _needOwnLayer = [
  'YourEntrySheet(',
  'ConfirmSheet(',
  'PictureViewer(',
  'CoverViewer(',
];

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
        source.contains('blocksSemantics: true') &&
        !source.contains('ownLayer: true')) {
      problems.add(
        '$path: blocksSemantics breaks a popover shown through an '
        'OverlayPortal (its nodes lose their parent); give the AppPopover '
        'ownLayer: true, or see PageDim',
      );
    }
    if (path != _pageDim &&
        _needOwnLayer.any(source.contains) &&
        !source.contains('ownLayer: true') &&
        !_defines(source)) {
      problems.add(
        '$path shows a modal that blocks the page through a portal without '
        'ownLayer: true; its nodes would lose their parent (see PageDim)',
      );
    }
    for (final m in _sheetDim.allMatches(source)) {
      final when = m.group(1) ?? 'true';
      if (!source.contains('ownLayer: $when,')) {
        problems.add(
          '$path gives a popover the sheet dim without ownLayer: $when; its '
          'nodes would lose their parent (see PageDim)',
        );
      }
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

// the file that declares the widget names it too
bool _defines(String source) => _needOwnLayer.any(
  (name) => source.contains('class ${name.replaceFirst('(', '')} '),
);
