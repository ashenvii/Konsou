import 'package:flutter_test/flutter_test.dart';

import '../../tool/semantics_check.dart';

const _good = {
  'lib/components/page_dim.dart': 'BlockSemantics(child: ColoredBox())',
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

  test('fails when a file makes its own dim', () {
    final files = {..._good, 'lib/b.dart': 'alpha: Tokens.dimAlpha'};
    expect(semanticsProblems(files), hasLength(1));
  });

  test('fails when a card copy is left in the tree', () {
    final files = {..._good, 'lib/a.dart': 'HeroMode(enabled: false)'};
    expect(semanticsProblems(files), hasLength(1));
  });
}
