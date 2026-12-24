import 'package:flutter_test/flutter_test.dart';

import '../../tool/semantics_check.dart';

const _good = {
  'lib/components/page_dim.dart':
      'BlockSemantics(blocking: blocksSemantics, child: ColoredBox())',
  'lib/app/quick_search_layer.dart': 'PageDim(blocksSemantics: true)',
  'lib/a.dart': 'ExcludeSemantics(child: HeroMode(enabled: false))',
};

void main() {
  test('passes when the dim blocks and the copy is excluded', () {
    expect(semanticsProblems(_good), isEmpty);
  });

  test('fails when the dim does not block the page behind', () {
    final files = {..._good, 'lib/components/page_dim.dart': 'ColoredBox()'};
    expect(semanticsProblems(files), hasLength(1));
  });

  test('fails when a popover blocks the page', () {
    final files = {..._good, 'lib/b.dart': 'PageDim(blocksSemantics: true)'};
    expect(semanticsProblems(files), hasLength(1));
  });

  test('passes when a popover on its own layer blocks the page', () {
    final files = {
      ..._good,
      'lib/b.dart': 'AppPopover(ownLayer: true) PageDim(blocksSemantics: true)',
    };
    expect(semanticsProblems(files), isEmpty);
  });

  test('fails when a blocking modal is shown through a plain portal', () {
    final files = {
      ..._good,
      'lib/b.dart': 'FadingPortal(overlay: YourEntrySheet())',
    };
    expect(semanticsProblems(files), hasLength(1));
  });

  test('passes when that modal is shown on its own layer', () {
    final files = {
      ..._good,
      'lib/b.dart': 'FadingPortal(ownLayer: true, overlay: YourEntrySheet())',
    };
    expect(semanticsProblems(files), isEmpty);
  });

  test('the sheet dim needs its own layer by the same condition', () {
    List<String> problems(String source) =>
        semanticsProblems({..._good, 'lib/b.dart': source});
    const always = 'backdrop: buildSheetDim,';
    const phone = 'backdrop: phone ? buildSheetDim : null,';
    expect(problems('ownLayer: true, $always'), isEmpty);
    expect(problems('ownLayer: phone, $phone'), isEmpty);
    expect(problems(always), hasLength(1));
    expect(problems('ownLayer: phone, $always'), hasLength(1));
    expect(problems('ownLayer: wide, $phone'), hasLength(1));
  });

  test('fails when a file makes its own dim', () {
    final files = {..._good, 'lib/b.dart': 'alpha: Tokens.dimAlpha'};
    expect(semanticsProblems(files), hasLength(1));
  });

  test('fails when a card copy is left in the tree', () {
    final files = {..._good, 'lib/a.dart': 'HeroMode(enabled: false)'};
    expect(semanticsProblems(files), hasLength(1));
  });
}
