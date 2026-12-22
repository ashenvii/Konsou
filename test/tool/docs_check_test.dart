import 'package:flutter_test/flutter_test.dart';

import '../../tool/docs_check.dart';

const _tokens = '''
  static const Color ground = Color(0xFF09090B);
  static const Color keyFace = Color(0xFF3A383D);
  static const Color popWash = Color(0x2EE0526A);
  static const double keyRadius = 5;
  static const double space1 = 4;
  static const double text1 = 12;
''';

String _design({
  String color = 'key-face: "#3A383D"',
  String radius = '5px',
  String space = '4px',
  String size = '12px',
  String body = 'Ground (#09090B), wash (#E0526A).',
}) =>
    '''
---
name: Konsou
colors:
  $color
typography:
  caption:
    fontSize: "$size"
    fontWeight: 400
rounded:
  square: "0px"
  key: "$radius"
spacing:
  space-1: "$space"
components:
  button:
    height: "36px"
---
$body
''';

List<String> _dead(String doc) => deadNames(
  'PRODUCT.md',
  doc,
  lib: {'lib/design/tokens.dart': "class AppMenu {} const file = 'konsou.db';"},
  exists: {'notes/PLAN.md', 'renders/', 'check.cmd'}.contains,
);

void main() {
  test('a plan at the limit passes and one over it does not', () {
    expect(planProblems('a' * planLimit), isEmpty);
    expect(planProblems('a' * (planLimit + 1)), hasLength(1));
  });

  test('windows line ends do not count against the plan', () {
    expect(planProblems('a\r\n' * (planLimit ~/ 2)), isEmpty);
  });

  test('files, commands and names in the code are alive', () {
    expect(
      _dead(
        r'`notes/PLAN.md` `renders/` `.\check` `tokens.dart` `AppMenu` '
        '`konsou.db`',
      ),
      isEmpty,
    );
  });

  test('a folder, a file or a class that is gone is reported', () {
    expect(_dead('`shots/`').single, contains('`shots/`'));
    expect(_dead('`old_tokens.dart`'), hasLength(1));
    expect(_dead('`AppMen`'), hasLength(1));
  });

  test('a design with the token values passes, windows line ends too', () {
    expect(designProblems(_design(), _tokens), isEmpty);
    expect(
      designProblems(_design().replaceAll('\n', '\r\n'), _tokens),
      isEmpty,
    );
  });

  test('a value that is not its token is reported', () {
    for (final design in [
      _design(color: 'key-face: "#2C2B2E"'),
      _design(color: 'key-side: "#3A383D"'),
      _design(radius: '6px'),
      _design(space: '5px'),
      _design(size: '14px'),
      _design(body: 'Teal (#00CCBB).'),
    ]) {
      expect(designProblems(design, _tokens), hasLength(1));
    }
  });

  test('a design with no values at its top is reported', () {
    expect(designProblems('# Design', _tokens), hasLength(1));
  });

  test('the index and its notes match both ways, each note once', () {
    const index = '- [A](a.md): one\n- [B](b.md): two\n';
    expect(indexProblems(index, {'a.md', 'b.md'}), isEmpty);
    expect(indexProblems(index, {'a.md'}).single, contains('b.md'));
    expect(indexProblems(index, {'a.md', 'b.md', 'c.md'}), hasLength(1));
    expect(indexProblems('$index$index', {'a.md', 'b.md'}), hasLength(2));
  });
}
