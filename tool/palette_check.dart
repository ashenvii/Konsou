/// Checks that nothing in lib/ keeps a color of the palette. A static or top
/// level variable is worked out once, so after a change from Dark to White it
/// would go on holding the old one. It has to be a getter.
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'tokens_check.dart';

/// Every shared variable in [files] that holds a color of the palette, itself
/// or through a getter or function made of one. [files] maps a path to its
/// source, and [tokensDart] is the source of the tokens.
List<String> paletteProblems(Map<String, String> files, String tokensDart) {
  final units = {
    for (final MapEntry(key: path, value: source) in files.entries)
      path: parseString(
        content: source,
        path: path,
        throwIfDiagnostics: false,
      ).unit,
  };
  // 'Class.name' everywhere, and 'path name' for what a file calls by the
  // bare name
  final changing = {
    for (final name in readPaletteNames(tokensDart)) 'Tokens.$name',
  };
  final members = [
    for (final MapEntry(key: path, value: unit) in units.entries)
      ..._sharedMembers(path, unit),
  ];
  var grew = true;
  while (grew) {
    grew = false;
    for (final member in members) {
      if (changing.contains(member.names.first)) continue;
      if (!_reads(member.body, member.path, member.owner, changing)) continue;
      changing.addAll(member.names);
      grew = true;
    }
  }
  return [
    for (final member in members)
      if (member.isKept && changing.contains(member.names.first))
        '${member.path}: ${member.name} keeps a color of the palette and would '
            'not change with it; make it a getter',
  ]..sort();
}

typedef _Member = ({
  String path,
  String? owner,
  String name,
  List<String> names,
  AstNode body,
  bool isKept,
});

Iterable<_Member> _sharedMembers(String path, CompilationUnit unit) sync* {
  _Member make(String? owner, String name, AstNode body, {bool kept = false}) =>
      (
        path: path,
        owner: owner,
        name: owner == null ? name : '$owner.$name',
        names: [
          if (owner == null) ...['$path $name', if (!_isPrivate(name)) name],
          if (owner != null) '$owner.$name',
        ],
        body: body,
        isKept: kept,
      );
  for (final node in unit.declarations) {
    if (node is TopLevelVariableDeclaration) {
      for (final v in node.variables.variables) {
        if (v.initializer case final value?) {
          yield make(null, v.name.lexeme, value, kept: true);
        }
      }
    }
    if (node is FunctionDeclaration) {
      yield make(null, node.name.lexeme, node.functionExpression.body);
    }
    if (node is! ClassDeclaration) continue;
    final owner = node.namePart.typeName.lexeme;
    final body = node.body;
    if (body is! BlockClassBody) continue;
    for (final member in body.members) {
      if (member is FieldDeclaration && member.isStatic) {
        for (final v in member.fields.variables) {
          if (v.initializer case final value?) {
            yield make(owner, v.name.lexeme, value, kept: true);
          }
        }
      }
      if (member is MethodDeclaration && member.isStatic) {
        yield make(owner, member.name.lexeme, member.body);
      }
      if (member is ConstructorDeclaration && member.factoryKeyword != null) {
        final name = member.name?.lexeme;
        if (name != null) yield make(owner, name, member.body);
      }
    }
  }
}

bool _isPrivate(String name) => name.startsWith('_');

bool _reads(AstNode body, String path, String? owner, Set<String> changing) {
  final reader = _Reader(path, owner, changing);
  body.accept(reader);
  return reader.found;
}

class _Reader extends RecursiveAstVisitor<void> {
  _Reader(this.path, this.owner, this.changing);

  final String path;
  final String? owner;
  final Set<String> changing;
  var found = false;

  // read when it is called, not when it is made
  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (node.parent is FunctionDeclaration) super.visitFunctionExpression(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _look('${node.prefix.name}.${node.identifier.name}');
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    if (target is SimpleIdentifier) {
      _look('${target.name}.${node.methodName.name}');
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final parent = node.parent;
    final isMember =
        parent is PrefixedIdentifier && parent.identifier == node ||
        parent is PropertyAccess && parent.propertyName == node ||
        parent is MethodInvocation &&
            parent.methodName == node &&
            parent.target != null ||
        parent is Label;
    if (isMember) return;
    if (owner != null) _look('$owner.${node.name}');
    _look('$path ${node.name}');
    if (!_isPrivate(node.name)) _look(node.name);
  }

  void _look(String name) => found = found || changing.contains(name);
}
