// Makes the files of a Windows release, for .github/workflows/release.yml.
//   dart run tool/release.dart version
//     prints the version in pubspec.yaml
//   dart run tool/release.dart installer <built app folder> <out folder> [makensis]
//     packs the built app into Konsou_<version>_x64-setup.exe
//   dart run tool/release.dart feed <installer> <its .sig>
//     writes latest.json beside the installer, once the signature passes the
//     same check Konsou makes before it installs
import 'dart:convert';
import 'dart:io';

import 'package:konsou/update/check_signature.dart';
import 'package:konsou/update/latest_release.dart';

const _exe = 'konsou.exe';
const _script = 'windows/installer/konsou.nsi';
const _downloads = String.fromEnvironment(
  'UPDATE_DOWNLOADS',
  defaultValue: 'https://github.com/ashenvii/Konsou/releases/download',
);

// a new PC cannot start Konsou without these
const _needed = [
  _exe,
  'flutter_windows.dll',
  'msvcp140.dll',
  'vcruntime140.dll',
  'vcruntime140_1.dll',
  'data',
];

Future<void> main(List<String> args) async {
  switch (args) {
    case ['version']:
      stdout.writeln(_readVersion());
    case ['installer', final source, final out]:
      await _pack(source, out, 'makensis');
    case ['installer', final source, final out, final makensis]:
      await _pack(source, out, makensis);
    case ['feed', final installer, final signature]:
      await _writeFeed(File(installer), File(signature));
    default:
      _fail('Say version, installer or feed; the top of this file has how.');
  }
}

Never _fail(String why) {
  stderr.writeln(why);
  exit(1);
}

String _readVersion() {
  final version = RegExp(
    r'^version: (\d+\.\d+\.\d+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())?.group(1);
  return version ?? _fail('No version like 1.0.0 in pubspec.yaml.');
}

Future<void> _pack(String source, String out, String makensis) async {
  final version = _readVersion();
  final folder = Directory(source).absolute;
  final names = [
    for (final item in folder.listSync())
      item.uri.pathSegments.lastWhere((part) => part.isNotEmpty),
  ];
  final present = {for (final name in names) name.toLowerCase()};
  final missing = [
    for (final name in _needed)
      if (!present.contains(name)) name,
  ];
  if (missing.isNotEmpty) _fail('Not in the build: ${missing.join(', ')}.');

  // the exe last, so a cut off install never leaves it without its files
  names.sort((a, b) {
    if (a == _exe || b == _exe) return a == b ? 0 : (a == _exe ? 1 : -1);
    return a.compareTo(b);
  });
  final outFolder = Directory(out).absolute..createSync(recursive: true);
  final items = File('${outFolder.path}/items.nsh')
    ..writeAsStringSync(
      [
        '!macro EachItem DO',
        for (final name in names) '  !insertmacro \${DO} "$name"',
        '!macroend',
        '',
      ].join('\n'),
    );
  final installer = '${outFolder.path}/${formatInstallerName(version)}';
  String windows(String path) => path.replaceAll('/', r'\');
  final process = await Process.start(makensis, [
    '/V3',
    '/WX',
    '/DPRODUCT=Konsou',
    '/DVERSION=$version',
    '/DSOURCE=${windows(folder.path)}',
    '/DITEMS=${windows(items.path)}',
    '/DOUTFILE=${windows(installer)}',
    windows(_script),
  ], mode: ProcessStartMode.inheritStdio);
  if (await process.exitCode != 0) _fail('makensis failed.');
  items.deleteSync();
  stdout.writeln(installer);
}

Future<void> _writeFeed(File installer, File signatureFile) async {
  final version = _readVersion();
  final name = formatInstallerName(version);
  final signature = signatureFile.readAsStringSync().trim();
  await checkSignature(
    installer,
    signature: signature,
    publicKey: releaseKey,
    name: name,
  );
  final file = {'signature': signature, 'url': '$_downloads/v$version/$name'};
  final feed = {
    'version': version,
    'notes': 'https://github.com/ashenvii/Konsou/releases/tag/v$version',
    'pub_date': DateTime.now().toUtc().toIso8601String(),
    // old Konsou looks under the way it was installed, then the plain name;
    // the one installer replaces both kinds
    'platforms': {
      'windows-x86_64': file,
      'windows-x86_64-nsis': file,
      'windows-x86_64-msi': file,
    },
  };
  File(
    '${installer.absolute.parent.path}/latest.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(feed)}\n');
}
