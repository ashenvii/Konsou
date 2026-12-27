// The one command that runs every gate. Run it from the repo root:
//   check            (Windows, uses check.cmd)
//   dart run tool/check.dart
// It runs all gates even when one fails, prints a summary, and exits with 1 if
// any gate failed. `--fast` skips code generation, the analyzer and tests, for
// working on the gates themselves. Every run also rewrites CODE_MAP.md.
import 'dart:io';

import 'code_map.dart' show codeMapPath, writeCodeMap;
import 'docs_check.dart';
import 'duplicates.dart';
import 'motion_rules.dart';
import 'name_rules.dart';
import 'palette_check.dart';
import 'semantics_check.dart';
import 'tokens_check.dart';

const _tokensDart = 'lib/design/tokens.dart';
const _paletteDart = 'lib/design/palette.dart';
const _timingsDart = 'lib/design/timings.dart';
const _netTimingsDart = 'lib/net/net_timings.dart';
const _tokensMd = 'notes/design/tokens.md';

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run check from the repo root, where pubspec.yaml is.');
    exit(2);
  }
  final fast = args.contains('--fast');
  final results = <(String, bool)>[];

  if (!fast) {
    results.add(('generated code is current', await _generated()));
    results.add(('analyzer', await _run('flutter', ['analyze'])));
    results.add(('tests', await _run('flutter', ['test'])));
  }
  results.add(('tokens match tokens.md, every token read', _tokens()));
  results.add(('nothing keeps a color of the palette', _kept()));
  results.add(('modals hide the page from the semantics tree', _semantics()));
  results.add(('motion never-do rules', _motion()));
  results.add(('no duplicated code', _duplicates()));
  results.add(('names follow RULES and GLOSSARY', _names()));
  results.add(('documents are short and name what exists', _docs()));
  results.add((
    'code map written, every public thing described and used',
    _codeMap(),
  ));

  stdout.writeln('\n--- check ---');
  for (final (name, ok) in results) {
    stdout.writeln('${ok ? 'pass' : 'FAIL'}  $name');
  }
  final failed = results.where((r) => !r.$2).length;
  stdout.writeln(failed == 0 ? 'All gates pass.' : '$failed gate(s) failed.');
  exit(failed == 0 ? 0 : 1);
}

Future<bool> _run(String executable, List<String> args) async {
  stdout.writeln('\n> $executable ${args.join(' ')}');
  final process = await Process.start(
    executable,
    args,
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );
  return await process.exitCode == 0;
}

bool _tokens() {
  stdout.writeln('\n> tokens against tokens.md');
  final md = File(_tokensMd);
  if (!md.existsSync()) {
    stdout.writeln('  $_tokensMd not found');
    return false;
  }
  final problems = tokenProblems(
    File(_tokensDart).readAsStringSync() +
        File(_paletteDart).readAsStringSync() +
        File(_timingsDart).readAsStringSync() +
        File(_netTimingsDart).readAsStringSync(),
    md.readAsStringSync(),
  )..addAll(unusedTokens(_libFiles((path) => path.endsWith('.dart'))));
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

bool _kept() {
  stdout.writeln('\n> colors kept in lib/');
  final problems = paletteProblems(
    _libFiles((path) => path.endsWith('.dart') && !path.endsWith('.g.dart')),
    File(_tokensDart).readAsStringSync(),
  );
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

bool _motion() {
  stdout.writeln('\n> motion never-do rules in lib/');
  final problems = motionProblems(_libFiles((path) => path.endsWith('.dart')));
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

bool _names() {
  stdout.writeln('\n> names in lib/');
  final problems = nameProblems(
    _libFiles((path) => path.endsWith('.dart') && !path.endsWith('.g.dart')),
  );
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

bool _docs() {
  stdout.writeln('\n> documents');
  final lib = _libFiles((path) => path.endsWith('.dart'));
  final design = File('DESIGN.md').readAsStringSync();
  final problems = [
    ...planProblems(File('notes/PLAN.md').readAsStringSync()),
    for (final (path, doc) in [
      ('PRODUCT.md', File('PRODUCT.md').readAsStringSync()),
      ('DESIGN.md', design),
    ])
      ...deadNames(
        path,
        doc,
        lib: lib,
        exists: (path) =>
            FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound,
      ),
    ...designProblems(
      design,
      File(_tokensDart).readAsStringSync() +
          File(_paletteDart).readAsStringSync(),
    ),
    ..._sessionNotes(),
  ];
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

/// Claude Code keeps its notes on this checkout outside the repo, in a folder
/// named after the checkout's path. Another machine or a worktree has none.
List<String> _sessionNotes() {
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  final checkout = Directory.current.path.replaceAll(
    RegExp('[^A-Za-z0-9]'),
    '-',
  );
  final folder = Directory('$home/.claude/projects/$checkout/memory');
  final index = File('${folder.path}/MEMORY.md');
  if (!index.existsSync()) {
    stdout.writeln('  no session notes for this checkout, skipped');
    return [];
  }
  return indexProblems(index.readAsStringSync(), {
    for (final f in folder.listSync())
      if (f.path.endsWith('.md') && !f.path.endsWith('MEMORY.md'))
        f.uri.pathSegments.last,
  });
}

bool _semantics() {
  stdout.writeln('\n> semantics rules for modals');
  final problems = semanticsProblems(
    _libFiles((path) => path.endsWith('.dart')),
  );
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

bool _codeMap() {
  stdout.writeln('\n> $codeMapPath');
  final problems = writeCodeMap();
  for (final p in problems) {
    stdout.writeln('  $p');
  }
  return problems.isEmpty;
}

/// Frozen copies, not ours to deduplicate: the old app's migrations rebuild
/// tables by repeating them. Generated `.g.dart` files are skipped as well.
const _notCheckedForDuplicates = {'lib/import/old_migrations.dart'};

bool _duplicates() {
  stdout.writeln('\n> duplicated code in lib/ and test/');
  bool keep(String path) =>
      path.endsWith('.dart') &&
      !path.endsWith('.g.dart') &&
      !_notCheckedForDuplicates.contains(path.replaceAll('\\', '/'));
  // each folder on its own: a test that spells out the fields or the sample
  // widgets the app has is not a copy of the app's logic
  final found = [
    ...findDuplicates(_libFiles(keep)),
    ...findDuplicates(_folderFiles('test', keep)),
  ];
  for (final d in found) {
    stdout.writeln('  $d');
  }
  return found.isEmpty;
}

/// Rebuilds drift's generated files and fails if that changed any of them, so
/// a stale `.g.dart` cannot be committed. The rebuilt files are left in place.
Future<bool> _generated() async {
  bool isGenerated(String path) => path.endsWith('.g.dart');
  final before = _libFiles(isGenerated);
  if (!await _run('dart', ['run', 'build_runner', 'build'])) return false;
  final after = _libFiles(isGenerated);
  // git checks files out with crlf on windows and build_runner writes lf
  String? lines(String? text) => text?.replaceAll('\r\n', '\n');
  final changed = {
    ...before.keys,
    ...after.keys,
  }.where((path) => lines(before[path]) != lines(after[path])).toList();
  for (final path in changed) {
    stdout.writeln('  $path was out of date and is now rebuilt; commit it');
  }
  return changed.isEmpty;
}

Map<String, String> _libFiles(bool Function(String path) keep) =>
    _folderFiles('lib', keep);

Map<String, String> _folderFiles(
  String folder,
  bool Function(String path) keep,
) => {
  for (final f in Directory(folder).listSync(recursive: true))
    if (f is File && keep(f.path))
      f.path.replaceAll('\\', '/'): f.readAsStringSync(),
};
