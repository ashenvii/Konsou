import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/name_rules.dart';

List<String> _check(
  String source, {
  Set<String> before = const {},
  Map<String, Set<String>> avoidedOk = const {},
}) => nameProblems(
  {'lib/a.dart': source},
  verbList: {'read', 'format'},
  before: before,
  avoided: {'poster', 'catch up'},
  avoidedOk: avoidedOk,
);

void main() {
  test('splits names into lowercase words', () {
    expect(splitWords('quickPanelIsSheet'), ['quick', 'panel', 'is', 'sheet']);
    expect(splitWords('_VideoTile'), ['video', 'tile']);
    expect(splitWords('readMALBody2'), ['read', 'mal', 'body', '2']);
  });

  test('a public function starts with a verb', () {
    expect(_check('int readCount() => 1;'), isEmpty);
    expect(_check('int countOf() => 1;'), hasLength(1));
  });

  test('private functions, getters, main and providers are left alone', () {
    expect(
      _check(
        'int _countOf() => 1;\n'
        'int get countOf => 1;\n'
        'void main() {}\n'
        '@riverpod\nint watchOrder(Ref ref) => 1;\n',
      ),
      isEmpty,
    );
  });

  test('a function named before the rule passes', () {
    expect(_check('int countOf() => 1;', before: {'countOf'}), isEmpty);
  });

  test('a name carrying an avoided word fails', () {
    expect(_check('class DetailPoster {}').single, contains('"poster"'));
    expect(_check('void readF(int posterGap) {}'), hasLength(1));
    expect(_check('void _catchUp() {}'), hasLength(1));
    expect(_check('final posterior = 1;'), isEmpty);
  });

  test('a name allowed in its file passes', () {
    expect(
      _check(
        'class DetailPoster {}',
        avoidedOk: {
          'lib/a.dart': {'DetailPoster'},
        },
      ),
      isEmpty,
    );
  });

  test('every avoided word is in a GLOSSARY.md avoid line', () {
    final avoid = [
      for (final line in File('GLOSSARY.md').readAsLinesSync())
        if (line.startsWith('_Avoid_:'))
          line
              .toLowerCase()
              .replaceAll('-', ' ')
              .replaceAll('re link', 'relink'),
    ].join('\n');
    for (final word in avoidedWords) {
      expect(avoid, contains(word), reason: word);
    }
  });
}
