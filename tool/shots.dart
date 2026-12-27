// Renders screen states to PNG files without opening a window or touching the
// mouse. Run it from the repo root:
//   shots                      (Windows, uses shots.cmd)
//   shots render_library_states_test.dart
//   dart run tool/shots.dart <test file name in test/> [output folder]
// With --white the app is drawn in White.
// It sets KONSOU_SHOTS for the render tests, runs one, and prints only
// pass or fail and the list of PNGs written, so the output stays short.
import 'dart:io';

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run shots from the repo root, where pubspec.yaml is.');
    exit(2);
  }
  final white = args.contains('--white');
  args = args.where((arg) => arg != '--white').toList();
  final name = args.isNotEmpty ? args[0] : 'render_library_states_test.dart';
  final folder = Directory(args.length > 1 ? args[1] : 'renders');
  final file = File('test/$name');
  if (!file.existsSync()) {
    stderr.writeln(
      'No test/$name. Render tests: '
      '${_renderTests().join(', ')}',
    );
    exit(2);
  }
  if (folder.existsSync()) {
    for (final f in folder.listSync().whereType<File>()) {
      if (f.path.endsWith('.png')) f.deleteSync();
    }
  } else {
    folder.createSync(recursive: true);
  }
  final result = await Process.run(
    'flutter',
    ['test', 'test/$name'],
    environment: {
      'KONSOU_SHOTS': folder.absolute.path,
      if (white) 'KONSOU_PALETTE': 'white',
    },
    runInShell: true,
  );
  final pngs = folder.listSync().whereType<File>().where(
    (f) => f.path.endsWith('.png'),
  );
  if (result.exitCode != 0) {
    final lines = '${result.stdout}'.trim().split('\n');
    stdout.writeln(
      lines.skip(lines.length > 25 ? lines.length - 25 : 0).join('\n'),
    );
  }
  stdout.writeln(result.exitCode == 0 ? 'rendered ok' : 'test failed');
  for (final f in pngs) {
    stdout.writeln('${f.path}  ${(f.lengthSync() / 1024).round()} KB');
  }
  exit(result.exitCode);
}

List<String> _renderTests() =>
    Directory('test')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.startsWith('render_'))
        .toList();
