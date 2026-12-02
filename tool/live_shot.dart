// Saves a PNG of the running debug app, no window focus and no input.
//   dart run tool/live_shot.dart launch [name] [width] [height]
//     starts the app, waits for it, saves the picture, closes the app
//   dart run tool/live_shot.dart <vm service url> [name] [width] [height]
//     uses an app that is already running
// It asks the Flutter inspector for a picture of the root widget and writes
// renders/<name>.png (name defaults to live). Prints only the saved path.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/live_shot.dart <launch|vm service url> '
      '[name] [width] [height]',
    );
    exit(2);
  }
  final name = args.length > 1 ? args[1] : 'live';
  final width = args.length > 2 ? args[2] : '1280';
  final height = args.length > 3 ? args[3] : '800';
  if (args[0] != 'launch') {
    await _shot(args[0], name, width, height);
    exit(0);
  }
  final env = Map<String, String>.from(Platform.environment);
  env['PATH'] = '${env['PATH']};C:/src/flutter/bin';
  final app = await Process.start(
    'flutter',
    ['run', '-d', 'windows'],
    runInShell: true,
    environment: env,
  );
  final url = Completer<String>();
  app.stdout.transform(utf8.decoder).listen((text) {
    final m = RegExp(r'Dart VM Service.*?(http://\S+)').firstMatch(text);
    if (m != null && !url.isCompleted) url.complete(m.group(1)!);
  });
  app.stderr.drain<void>();
  var code = 0;
  try {
    final found = await url.future.timeout(const Duration(minutes: 5));
    await Future<void>.delayed(const Duration(seconds: 3));
    await _shot(found, name, width, height);
  } on Object catch (e) {
    stderr.writeln('Failed: $e');
    code = 1;
  }
  app.stdin.writeln('q');
  await app.exitCode.timeout(
    const Duration(seconds: 15),
    onTimeout: () {
      Process.runSync('taskkill', ['/F', '/IM', 'konsou.exe']);
      return 0;
    },
  );
  exit(code);
}

Future<void> _shot(
  String address,
  String name,
  String width,
  String height,
) async {
  var url = address.replaceFirst('http://', 'ws://');
  if (!url.endsWith('/ws')) url = '${url.endsWith('/') ? url : '$url/'}ws';
  final ws = await WebSocket.connect(url);
  var id = 0;
  final pending = <int, Completer<Map>>{};
  ws.listen((m) {
    final j = jsonDecode(m as String) as Map;
    pending.remove(j['id'])?.complete(j);
  });
  Future<Map> call(String method, Map<String, dynamic> params) {
    final c = Completer<Map>();
    pending[++id] = c;
    ws.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return c.future.timeout(const Duration(seconds: 25));
  }

  final vm = await call('getVM', {});
  final iso = ((vm['result'] as Map)['isolates'] as List).first['id'];
  final tree = await call('ext.flutter.inspector.getRootWidgetSummaryTree', {
    'isolateId': iso,
    'objectGroup': 'live_shot',
  });
  final root = ((tree['result'] as Map)['result'] as Map)['valueId'];
  final shot = await call('ext.flutter.inspector.screenshot', {
    'isolateId': iso,
    'id': root,
    'width': width,
    'height': height,
    'margin': '0',
    'maxPixelRatio': '1',
    'debugPaint': 'false',
  });
  final data = (shot['result'] as Map?)?['result'];
  if (data is! String) {
    stderr.writeln('No picture returned: ${jsonEncode(shot)}');
    throw StateError('no picture returned');
  }
  Directory('renders').createSync(recursive: true);
  final file = File('renders/$name.png')..writeAsBytesSync(base64Decode(data));
  stdout.writeln(file.path);
  await ws.close();
}
