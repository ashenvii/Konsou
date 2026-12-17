/// Writes the picture notes for the Konsou Obsidian vault: the folder map, the
/// ticket board and the screens page. Reads lib/, notes/tickets/, renders/ and
/// CODE_MAP.md; writes only into the vault folder.
///   dart run tool/vault_map.dart [vault folder]
/// The vault folder defaults to the KONSOU_VAULT environment variable, then to
/// Konsou-Map in the home folder.
library;

import 'dart:convert';
import 'dart:io';

/// Folders every other folder uses. Drawn as a band, not as arrows.
const everyoneUses = {'lib/design', 'lib/components', 'lib/icons'};

/// Rows of the map, top to bottom, with a name for each.
const layers = <String, List<String>>{
  'What you see': [
    'lib/screens/library',
    'lib/screens/detail',
    'lib/gallery',
    'lib/shell',
  ],
  'Wiring': ['lib/app'],
  'What the app works out': [
    'lib/library',
    'lib/detail',
    'lib/search',
    'lib/covers',
  ],
  'Talking and storing': [
    'lib/mal',
    'lib/sync',
    'lib/import',
    'lib/net',
    'lib/data',
  ],
};

void main(List<String> args) {
  final home = Platform.environment['USERPROFILE'] ?? '.';
  final vault = Directory(
    args.isNotEmpty
        ? args.first
        : Platform.environment['KONSOU_VAULT'] ?? '$home\\Konsou-Map',
  );
  vault.createSync(recursive: true);

  final purposes = readPurposes();
  final edges = readEdges();
  write(vault, '1 Map.md', mapPage(purposes, edges));
  write(vault, '2 Board.canvas', boardCanvas());
  write(vault, '3 Screens.md', screensPage(vault));
  write(vault, '0 Start here.md', startPage());
  stdout.writeln('Wrote the vault at ${vault.path}');
}

void write(Directory vault, String name, String text) =>
    File('${vault.path}/$name').writeAsStringSync(text);

/// Folder purposes, taken from CODE_MAP.md so there is one list of them.
Map<String, String> readPurposes() {
  final out = <String, String>{};
  final f = File('CODE_MAP.md');
  if (!f.existsSync()) return out;
  final re = RegExp(r'^- \*\*(lib[^*]*)\*\*: (.*)$');
  for (final line in f.readAsLinesSync()) {
    final m = re.firstMatch(line);
    if (m != null) out[m.group(1)!] = m.group(2)!;
  }
  return out;
}

/// Which folder imports which, counted from the real import lines.
Map<String, Set<String>> readEdges() {
  final out = <String, Set<String>>{};
  for (final e in Directory('lib').listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.dart')) continue;
    if (e.path.endsWith('.g.dart')) continue;
    final from = folderOf(e.path);
    for (final line in e.readAsLinesSync()) {
      final m = RegExp(r'''^(?:import|export) ['"]([^'"]+)['"]''')
          .firstMatch(line);
      if (m == null) continue;
      final target = m.group(1)!;
      String? to;
      if (target.startsWith('package:konsou/')) {
        to = folderOf('lib/${target.substring('package:konsou/'.length)}');
      } else if (target.startsWith('.')) {
        final base = e.path.replaceAll('\\', '/');
        final dir = base.substring(0, base.lastIndexOf('/'));
        to = folderOf(Uri.parse('$dir/').resolve(target).path);
      }
      if (to == null || to == from || !to.startsWith('lib')) continue;
      out.putIfAbsent(from, () => {}).add(to);
    }
  }
  return out;
}

String folderOf(String path) {
  final p = path.replaceAll('\\', '/');
  final i = p.lastIndexOf('/');
  return i < 0 ? 'lib' : p.substring(0, i);
}

String id(String folder) => folder.replaceAll('/', '_');

String mapPage(Map<String, String> purposes, Map<String, Set<String>> edges) {
  final b = StringBuffer()
    ..writeln('# How the app is built')
    ..writeln()
    ..writeln(
      'Each box is a folder in `lib/`. An arrow means "reads from". '
      'Arrows run downward: screens on top, storage at the bottom. '
      'Written by `tool/vault_map.dart`; do not edit by hand.',
    )
    ..writeln()
    ..writeln('```mermaid')
    ..writeln('flowchart TB');
  var i = 0;
  for (final layer in layers.entries) {
    b.writeln('  subgraph L$i["${layer.key}"]');
    b.writeln('    direction LR');
    for (final f in layer.value) {
      b.writeln('    ${id(f)}["${f.replaceFirst('lib/', '')}"]');
    }
    b.writeln('  end');
    i++;
  }
  b.writeln('  subgraph LB["Used by everything"]');
  b.writeln('    direction LR');
  for (final f in everyoneUses) {
    b.writeln('    ${id(f)}["${f.replaceFirst('lib/', '')}"]');
  }
  b.writeln('  end');
  final shown = {for (final l in layers.values) ...l};
  var n = 0;
  for (final from in edges.keys.toList()..sort()) {
    if (!shown.contains(from)) continue;
    for (final to in edges[from]!.toList()..sort()) {
      if (!shown.contains(to)) continue;
      b.writeln('  ${id(from)} --> ${id(to)}');
      n++;
    }
  }
  b
    ..writeln('  classDef see fill:#2a1a22,stroke:#EF5A5F,color:#eee')
    ..writeln('  classDef store fill:#1a2a22,stroke:#3DD6A0,color:#eee')
    ..writeln('  class ${layers.values.first.map(id).join(',')} see')
    ..writeln('  class ${layers.values.last.map(id).join(',')} store')
    ..writeln('```')
    ..writeln()
    ..writeln(
      '$n arrows drawn. Arrows into the bottom band are left out '
      'because every folder uses it.',
    )
    ..writeln()
    ..writeln('## What each folder is for')
    ..writeln();
  for (final layer in layers.entries) {
    b.writeln('**${layer.key}**');
    b.writeln();
    for (final f in layer.value) {
      b.writeln('- `${f.replaceFirst('lib/', '')}`: ${purposes[f] ?? ''}');
    }
    b.writeln();
  }
  b.writeln('**Used by everything**');
  b.writeln();
  for (final f in everyoneUses) {
    b.writeln('- `${f.replaceFirst('lib/', '')}`: ${purposes[f] ?? ''}');
  }
  return b.toString();
}

class Ticket {
  Ticket(this.file, this.title, this.state);
  final String file;
  final String title;
  final String state;
}

/// done, ready (agent or human), waiting (needs-*), open (no label), wontfix.
Ticket readTicket(File f) {
  final lines = f.readAsLinesSync();
  final title = lines.isEmpty
      ? f.path
      : lines.first.replaceFirst(RegExp(r'^#\s*'), '');
  var state = 'open';
  for (final line in lines.take(12)) {
    if (line.startsWith('Done')) {
      state = 'done';
      break;
    }
    final m = RegExp(r'^Status:\s*(\S+)').firstMatch(line);
    if (m != null) {
      final s = m.group(1)!;
      state = s.startsWith('ready')
          ? 'ready'
          : s.startsWith('needs')
          ? 'waiting'
          : s;
      break;
    }
  }
  return Ticket(f.uri.pathSegments.last, title, state);
}

String boardCanvas() {
  final dir = Directory('notes/tickets');
  final tickets =
      dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.md'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final cols = <String, (String, String)>{
    'open': ('Not marked done', '3'),
    'ready': ('Ready to build', '5'),
    'waiting': ('Waiting on an answer', '2'),
    'done': ('Done', '4'),
    'wontfix': ('Will not do', '1'),
  };
  final byState = <String, List<Ticket>>{};
  for (final f in tickets) {
    final t = readTicket(f);
    byState
        .putIfAbsent(cols.containsKey(t.state) ? t.state : 'open', () => [])
        .add(t);
  }
  const w = 320, h = 80, gap = 20, colGap = 60;
  final nodes = <Map<String, Object>>[];
  var x = 0;
  for (final key in cols.keys) {
    final list = byState[key] ?? const <Ticket>[];
    if (list.isEmpty) continue;
    final (label, color) = cols[key]!;
    nodes.add({
      'id': 'head-$key',
      'type': 'text',
      'text': '## $label (${list.length})',
      'x': x,
      'y': -120,
      'width': w,
      'height': 70,
      'color': color,
    });
    for (var i = 0; i < list.length; i++) {
      nodes.add({
        'id': 't-${list[i].file}',
        'type': 'text',
        'text': list[i].title,
        'x': x,
        'y': i * (h + gap),
        'width': w,
        'height': h,
        'color': color,
      });
    }
    x += w + colGap;
  }
  return const JsonEncoder.withIndent('  ')
      .convert({'nodes': nodes, 'edges': <Object>[]});
}

String screensPage(Directory vault) {
  final b = StringBuffer()
    ..writeln('# Screens')
    ..writeln()
    ..writeln(
      'Pictures from `renders/`, copied here. Under each group, the '
      'widget names to look for in the code (VS Code: Ctrl+P, type the name).',
    )
    ..writeln();
  final out = Directory('${Directory.current.path}/renders');
  if (!out.existsSync()) return b.toString();
  final vaultShots = Directory('${vault.path}/Screens');
  final groups = <String, List<File>>{};
  for (final e in out.listSync(recursive: true)) {
    if (e is! File || !e.path.endsWith('.png')) continue;
    final rel = e.path.replaceAll('\\', '/').split('/renders/').last;
    final group = rel.contains('/') ? rel.split('/').first : 'general';
    groups.putIfAbsent(group, () => []).add(e);
  }
  vaultShots.createSync(recursive: true);
  for (final g in groups.entries) {
    b.writeln('## ${g.key}');
    b.writeln();
    for (final f in g.value..sort((a, c) => a.path.compareTo(c.path))) {
      final name = '${g.key}_${f.uri.pathSegments.last}';
      f.copySync('${vaultShots.path}/$name');
      b.writeln('**${f.uri.pathSegments.last.replaceAll('.png', '')}**');
      b.writeln();
      b.writeln('![[$name|420]]');
      b.writeln();
    }
  }
  b.writeln('## The widget tree of each screen');
  b.writeln();
  b.writeln('Top three levels, from `CODE_MAP.md`.');
  b.writeln();
  b.writeln('```');
  final map = File('CODE_MAP.md');
  if (map.existsSync()) {
    final lines = map.readAsLinesSync();
    final start = lines.indexOf('## Screens');
    var inBlock = false;
    for (var i = start + 1; i < lines.length; i++) {
      final l = lines[i];
      if (l.startsWith('## ')) break;
      if (l == '```') {
        inBlock = !inBlock;
        continue;
      }
      if (!inBlock) continue;
      final indent = l.length - l.trimLeft().length;
      if (indent <= 4 && !l.contains('(above)')) b.writeln(l);
    }
  }
  b.writeln('```');
  return b.toString();
}

String startPage() => '''# Konsou map

Three pages, all drawn from the real project. Nothing here is typed by hand.

- [[1 Map]]: the folders of the app and who reads from whom.
- [[2 Board.canvas|2 Board]]: every ticket as a card, by state.
- [[3 Screens]]: pictures of the screens and the widgets they are made of.

To refresh, run in the project folder:

```
dart run tool/code_map.dart
dart run tool/vault_map.dart
```
''';
