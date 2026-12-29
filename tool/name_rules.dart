/// Naming rules a script can see: a public top-level function starts with a
/// verb (notes/RULES.md, Names), and no name we write uses a word GLOSSARY.md
/// says to avoid.
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// First words a function name may start with. A new verb is added here.
const verbs = {
  'add',
  'build',
  'capitalise',
  'check',
  'choose',
  'close',
  'compare',
  'count',
  'decode',
  'describe',
  'discard',
  'drain',
  'draw',
  'edit',
  'encode',
  'explain',
  'export',
  'filter',
  'find',
  'fit',
  'fold',
  'format',
  'generate',
  'get',
  'go',
  'group',
  'handle',
  'has',
  'hash',
  'hold',
  'import',
  'is',
  'join',
  'link',
  'list',
  'listen',
  'load',
  'log',
  'mark',
  'measure',
  'merge',
  'open',
  'order',
  'pack',
  'parse',
  'pick',
  'place',
  'plan',
  'rank',
  'read',
  'redraw',
  'reload',
  'remove',
  'restore',
  'save',
  'scrub',
  'send',
  'share',
  'shrink',
  'snap',
  'sort',
  'split',
  'start',
  'step',
  'suggest',
  'tint',
  'toggle',
  'unpack',
  'watch',
  'write',
};

/// Words from the `_Avoid_` lines of GLOSSARY.md that a name can carry. Left
/// out: plain code words (item, row, load, source, widget, group, query,
/// result) and any avoid word the glossary limits with "(for ...)".
const avoidedWords = {
  'active season',
  'adult filter',
  'advanced search',
  'airing soon',
  'anime page',
  'artwork',
  'backbone',
  'backfill',
  'badge',
  'broken link',
  'bulk fetch',
  'cache',
  'candidate',
  'cat icon',
  'catalog',
  'catch up',
  'catching up',
  'collection',
  'column labels',
  'conflict',
  'crawl',
  'currently airing',
  'details view',
  'divider',
  'empty state',
  'explore',
  'facet',
  'feed',
  'filter builder',
  'filter bar',
  'filter menu',
  'ghost button',
  'global search',
  'hover card',
  'inbox',
  'input box',
  'latest season',
  'link dialog',
  'logo cat',
  'logo menu',
  'main chain',
  'match screen',
  'metadata',
  'mini player',
  'modal portal',
  'my list',
  'orphan',
  'override',
  'partial row',
  'pill',
  'placeholder',
  'poster',
  'prefetch',
  'refinement',
  'relink',
  'result set',
  'root portal',
  'safe mode',
  'save file',
  'section label',
  'series',
  'series order',
  'shimmer button',
  'snackbar',
  'sort menu',
  'status bar',
  'stub',
  'table head',
  'text box',
  'theme value',
  'thumbnail',
  'tile',
  'timeline',
  'tombstone',
  'unmatched',
  'up next',
  'upload',
  'user data',
  'view options',
};

/// The words of [name], lowercased: `quickPanelIsSheet` is quick panel is
/// sheet, `_VideoTile` is video tile.
List<String> splitWords(String name) => [
  for (final m in RegExp(
    r'[A-Z]+(?![a-z])|[A-Z]?[a-z]+|\d+',
  ).allMatches(name.replaceAll('_', ' ')))
    m.group(0)!.toLowerCase(),
];

bool _carries(List<String> words, String phrase) {
  final want = phrase.split(' ');
  for (var i = 0; i + want.length <= words.length; i++) {
    var same = true;
    for (var k = 0; k < want.length && same; k++) {
      same = words[i + k] == want[k];
    }
    if (same) return true;
  }
  return false;
}

/// Problems in [files], a map of lib path to source, generated files left
/// out by the caller.
List<String> nameProblems(
  Map<String, String> files, {
  Set<String> verbList = verbs,
  Set<String> avoided = avoidedWords,
}) {
  final problems = <String>[];
  for (final path in files.keys.toList()..sort()) {
    final unit = parseString(
      content: files[path]!,
      path: path,
      throwIfDiagnostics: false,
    ).unit;
    for (final member in unit.declarations.whereType<FunctionDeclaration>()) {
      final name = member.name.lexeme;
      final isProvider = member.metadata.any(
        (a) => a.name.name.toLowerCase() == 'riverpod',
      );
      if (name.startsWith('_') ||
          name == 'main' ||
          member.isGetter ||
          isProvider) {
        continue;
      }
      final first = splitWords(name).first;
      if (!verbList.contains(first)) {
        problems.add(
          '$path: $name does not start with a verb (RULES, Names); '
          'rename it, or add "$first" to verbs in tool/name_rules.dart if it '
          'is one',
        );
      }
    }
    final names = _Declared();
    unit.accept(names);
    for (final name in names.found) {
      final words = splitWords(name);
      for (final phrase in avoided) {
        if (_carries(words, phrase)) {
          problems.add(
            '$path: $name carries "$phrase", which GLOSSARY.md says to avoid',
          );
        }
      }
    }
  }
  return problems;
}

class _Declared extends RecursiveAstVisitor<void> {
  final found = <String>{};

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    found.add(node.namePart.typeName.lexeme);
    super.visitClassDeclaration(node);
  }

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    found.add(node.namePart.typeName.lexeme);
    super.visitEnumDeclaration(node);
  }

  @override
  void visitEnumConstantDeclaration(EnumConstantDeclaration node) {
    found.add(node.name.lexeme);
    super.visitEnumConstantDeclaration(node);
  }

  @override
  void visitMixinDeclaration(MixinDeclaration node) {
    found.add(node.name.lexeme);
    super.visitMixinDeclaration(node);
  }

  @override
  void visitGenericTypeAlias(GenericTypeAlias node) {
    found.add(node.name.lexeme);
    super.visitGenericTypeAlias(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    found.add(node.name.lexeme);
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    found.add(node.name.lexeme);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    found.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final p in node.parameters) {
      if (p.name case final name?) found.add(name.lexeme);
    }
    super.visitFormalParameterList(node);
  }
}
