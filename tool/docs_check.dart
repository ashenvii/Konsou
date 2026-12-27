/// Keeps the short documents true: the plan stays short, PRODUCT.md and
/// DESIGN.md name only files, code and values that exist, and the index of the
/// session notes lists each note once. What a sentence claims is not read here;
/// notes/RULES.md says when to reread them.
library;

import 'tokens_check.dart';

/// Room for the steps, the look list and what is in hand.
const planLimit = 8000;

/// Says so when the plan holds finished work that belongs in the log.
List<String> planProblems(String plan) {
  final length = plan.replaceAll('\r\n', '\n').length;
  if (length <= planLimit) return [];
  return [
    'notes/PLAN.md is $length characters, over $planLimit; '
        'move finished paragraphs to the top of notes/archive/PLAN_LOG.md',
  ];
}

/// Every name in backticks in [doc] that is no file and is not in [lib].
/// [lib] maps a path to its source.
List<String> deadNames(
  String docPath,
  String doc, {
  required Map<String, String> lib,
  required bool Function(String path) exists,
}) {
  bool alive(String name) {
    if (exists(name) || exists('$name.cmd')) return true;
    if (name.contains('/')) return false;
    final word = RegExp('(?<!\\w)${RegExp.escape(name)}(?!\\w)');
    return lib.keys.any((path) => path.endsWith('/$name')) ||
        lib.values.any(word.hasMatch);
  }

  final names = {
    for (final m in RegExp(r'`([^`\s]+)`').allMatches(doc))
      m.group(1)!.replaceFirst(RegExp(r'^\.[\\/]'), ''),
  };
  return [
    for (final name in names)
      if (!alive(name)) '$docPath names `$name`, which does not exist',
  ];
}

/// Where the values in DESIGN.md are not the ones in [tokensDart]. At its top
/// stand the values in Dark.
List<String> designProblems(String design, String tokensDart) {
  final both = readDartTokens(tokensDart);
  final tokens = both.map(
    (name, value) => MapEntry(name, value.split(' | ').first),
  );
  final problems = <String>[];
  final parts = design
      .replaceAll('\r\n', '\n')
      .split(RegExp(r'^---$', multiLine: true));
  if (parts.length < 3) return ['DESIGN.md has no values at its top'];

  void compare(String shown, String token, String value) {
    if (tokens[token] == value.toUpperCase()) return;
    problems.add(
      'DESIGN.md has $shown as $value, but $token is '
      '${tokens[token] ?? 'not a token'}',
    );
  }

  final textSizes = {
    for (final MapEntry(:key, :value) in tokens.entries)
      if (RegExp(r'^text\d$').hasMatch(key)) value,
  };
  var section = '';
  for (final line in parts[1].split('\n')) {
    final heading = RegExp(r'^(\w+):$').firstMatch(line);
    if (heading != null) section = heading.group(1)!;
    final entry = RegExp(r'^ +([\w-]+): "#?([0-9A-Fa-f]+)(?:px)?"$')
        .firstMatch(line);
    if (entry == null) continue;
    final (name, value) = (entry.group(1)!, entry.group(2)!);
    final token = name.replaceAllMapped(
      RegExp(r'-(\w)'),
      (m) => m.group(1)!.toUpperCase(),
    );
    switch (section) {
      case 'colors' || 'spacing':
        compare(name, token, value);
      case 'rounded' when value != '0':
        compare(name, '${token}Radius', value);
      case 'typography' when name == 'fontSize' && !textSizes.contains(value):
        problems.add('DESIGN.md has a font size of $value, not a text token');
    }
  }

  final colors = {
    for (final value in both.values.expand((value) => value.split(' | ')))
      if (RegExp(r'^([0-9A-F]{6}|[0-9A-F]{8})$').hasMatch(value))
        value.substring(value.length - 6),
  };
  final written = {
    for (final m in RegExp(
      r'#([0-9A-Fa-f]{6})\b',
    ).allMatches(parts.skip(2).join()))
      m.group(1)!.toUpperCase(),
  };
  for (final color in written.difference(colors)) {
    problems.add('DESIGN.md writes #$color, which is no token');
  }
  return problems;
}

/// Where the [index] and the [notes] beside it, by file name, disagree.
List<String> indexProblems(String index, Set<String> notes) {
  final listed = [
    for (final m in RegExp(r'\]\(([^)/]+\.md)\)').allMatches(index))
      m.group(1)!,
  ];
  final once = listed.toSet();
  return [
    for (final note in once.difference(notes))
      'the notes index lists $note, which is gone',
    for (final note in notes.difference(once))
      '$note is not in the notes index',
    for (final note in once)
      if (listed.where((l) => l == note).length > 1)
        'the notes index lists $note more than once',
  ];
}
