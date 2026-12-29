import 'package:flutter_test/flutter_test.dart';

import '../../tool/motion_rules.dart';

void main() {
  test('passes plain code and the places that are allowed', () {
    expect(
      motionProblems({
        'lib/a.dart': 'FadeTransition(opacity: x, child: y);',
        'lib/components/flap.dart': 'Opacity(opacity: 0, child: old);',
        'lib/b.dart': '// Opacity(opacity: 0) is slow',
      }),
      isEmpty,
    );
  });

  test('fails a layer made where none is allowed', () {
    final found = motionProblems({
      'lib/a.dart': 'child: Opacity(opacity: 0.5, child: x),',
      'lib/b.dart': 'BackdropFilter(filter: f)',
      'lib/c.dart': 'ShaderMask(shaderCallback: s)',
    });
    expect(found, hasLength(3));
    expect(found.first, startsWith('lib/a.dart:1'));
  });

  test('fails a blur whose strength is worked out, not one that stays', () {
    expect(
      motionProblems({
        'lib/a.dart': 'ImageFilter.blur(sigmaX: Tokens.barBlur * share)',
        'lib/b.dart': 'ImageFilter.blur(sigmaX: Tokens.barBlur)',
      }),
      [startsWith('lib/a.dart:1')],
    );
  });

  test('does not mistake AnimatedOpacity or a method for Opacity', () {
    expect(
      motionProblems({
        'lib/a.dart': 'AnimatedOpacity(opacity: 1); x.Opacity(1); myOpacity(1)',
      }),
      isEmpty,
    );
  });

  test('fails a shader built anywhere, the skeleton too, a true shouldRepaint, '
      'a ListView of children and a hard-coded frame time', () {
    expect(
      motionProblems({
        'lib/a.dart': 'gradient.createShader(rect)',
        'lib/components/skeleton.dart': 'gradient.createShader(rect)',
        'lib/b.dart': 'bool shouldRepaint(P old) => true;',
        'lib/c.dart': 'ListView(children: rows)',
        'lib/d.dart': 'const frame = 16.7;',
        'lib/e.dart': 'final dt = 1 / 60;',
      }),
      hasLength(6),
    );
  });
}
