import 'package:flutter_test/flutter_test.dart';

import '../../tool/palette_check.dart';

const _tokens = '''
abstract final class Tokens {
  static Palette palette = Palette.dark;
  static Color get ink => palette.ink;
  static const Color popFill = Color(0xFFC8324F);
}
''';

List<String> _check(String source) =>
    paletteProblems({'lib/a.dart': source}, _tokens);

void main() {
  test('a getter and a fixed color are fine', () {
    expect(
      _check('''
class A {
  static Color get edge => Tokens.ink.withValues(alpha: 0.1);
  static final fill = Paint()..color = Tokens.popFill;
}
'''),
      isEmpty,
    );
  });

  test('a color kept in a static or top level variable fails', () {
    expect(_check('final line = Border.all(color: Tokens.ink);'), hasLength(1));
    expect(
      _check('class A { static final edge = Tokens.ink; }').single,
      contains('A.edge'),
    );
  });

  test('so does one that comes through a getter or a function', () {
    expect(
      _check('''
class A { static Color get edge => Tokens.ink; }
final kept = A.edge;
'''),
      hasLength(1),
    );
    expect(
      _check('''
Paint _fill() => Paint()..color = Tokens.ink;
final _kept = _fill();
'''),
      hasLength(1),
    );
  });

  test('a function kept in a variable reads the color when it is called', () {
    expect(_check('final draw = () => Tokens.ink;'), isEmpty);
  });
}
