import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import 'databases.dart';

const _copiesKept = 7;

final _copyName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}\.db$');
final _partName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}\.db\.part$');

/// Saves the record in [folder] as `copies/konsou-YYYY-MM-DD.db`, once per
/// day, and deletes the oldest copies past the newest seven. Runs on its own
/// isolate and connection, so reads and edits do not wait for it.
Future<void> saveDailyCopy(Directory folder, DateTime today) {
  final path = folder.path;
  return Isolate.run(() => _saveCopy(path, today));
}

void _saveCopy(String folder, DateTime today) {
  final separator = Platform.pathSeparator;
  final copies = Directory('$folder${separator}copies')
    ..createSync(recursive: true);
  final date = today.toIso8601String().substring(0, 10);
  final name = 'konsou-$date.db';
  final copy = File('${copies.path}$separator$name');
  if (copy.existsSync()) return;

  for (final left in _listNamed(copies, _partName)) {
    left.deleteSync();
  }
  final part = File('${copy.path}.part');
  try {
    _writeCopy('$folder$separator$recordDatabaseName', part.path);
    part.renameSync(copy.path);
  } finally {
    // a full disk must not stay full of half a copy
    if (part.existsSync()) part.deleteSync();
  }
  _removeOldest(copies, name);
}

void _writeCopy(String recordPath, String copyPath) {
  // read only: the live file cannot be changed from here
  final record = sqlite3.open(recordPath, mode: OpenMode.readOnly);
  try {
    record.execute('PRAGMA busy_timeout = 5000');
    // one read of a single moment, wal included; the package's backup call
    // retries a locked file for ever
    record.execute('VACUUM INTO ?', [copyPath]);
  } finally {
    record.close();
  }
}

// Copies dated after today come from a wrong clock, now or then. They are not
// counted and not deleted, so a clock set back never removes a good copy.
void _removeOldest(Directory copies, String todayName) {
  final dated = [
    for (final file in _listNamed(copies, _copyName))
      if (_nameOf(file).compareTo(todayName) <= 0) file,
  ]..sort((a, b) => _nameOf(b).compareTo(_nameOf(a)));
  for (final old in dated.skip(_copiesKept)) {
    try {
      old.deleteSync();
    } on FileSystemException {
      // open in another program; the next copy tries again
    }
  }
}

List<File> _listNamed(Directory folder, RegExp name) => [
  for (final file in folder.listSync(followLinks: false).whereType<File>())
    if (name.hasMatch(_nameOf(file))) file,
];

String _nameOf(File file) => file.uri.pathSegments.last;
