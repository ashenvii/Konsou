import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import 'databases.dart';

const _copiesKept = 7;
const _extraCopiesKept = 3;

final _copyName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}\.db$');
final _extraName = RegExp(
  r'^konsou-(\d{4}-\d{2}-\d{2})-(\d{2})(\d{2})(\d{2})\.db$',
);
final _partName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}(-\d{6})?\.db\.part$');

/// A saved copy of the record. A daily one has a date only; [isExtra] marks
/// one made at a moment, before a change to the whole list.
typedef LocalCopy = ({File file, DateTime savedAt, bool isExtra, int titles});

/// Saves the record in [folder] as `copies/konsou-YYYY-MM-DD.db`, once per
/// day, and deletes the oldest copies past the newest seven. Runs on its own
/// isolate and connection, so reads and edits do not wait for it.
Future<void> saveDailyCopy(Directory folder, DateTime today) {
  final path = folder.path;
  return Isolate.run(() => _saveCopy(path, today));
}

void _saveCopy(String folder, DateTime today) {
  final copies = _openCopies(folder);
  final name = 'konsou-${_writeDay(today)}.db';
  _writeNamed(folder, copies, name);
  _removeOldest(copies, _copyName, name, _copiesKept);
}

/// Saves the record as it is now, next to the daily copies, before a change
/// to the whole list. The newest three are kept, and [keep] with them: the
/// copy that change is about to read.
Future<void> saveExtraCopy(Directory folder, DateTime now, {File? keep}) {
  final path = folder.path;
  final kept = keep == null ? null : _nameOf(keep);
  return Isolate.run(() {
    final copies = _openCopies(path);
    var time = now;
    // a copy of this second is of an earlier state, so it is not this one
    while (_fileNamed(copies, _nameExtra(time)).existsSync()) {
      time = time.add(const Duration(seconds: 1));
    }
    final name = _nameExtra(time);
    _writeNamed(path, copies, name);
    _removeOldest(copies, _extraName, name, _extraCopiesKept, keep: kept);
  });
}

String _nameExtra(DateTime time) {
  final clock = [
    for (final part in [time.hour, time.minute, time.second])
      '$part'.padLeft(2, '0'),
  ].join();
  return 'konsou-${_writeDay(time)}-$clock.db';
}

File _fileNamed(Directory copies, String name) =>
    File('${copies.path}${Platform.pathSeparator}$name');

/// The saved copies, newest first. One that cannot be read is left out.
Future<List<LocalCopy>> listLocalCopies(Directory folder) {
  final path = folder.path;
  return Isolate.run(() {
    final copies = Directory('$path${Platform.pathSeparator}copies');
    if (!copies.existsSync()) return <LocalCopy>[];
    return [
      for (final file in _listNamed(copies, _copyName)) ?_readCopy(file),
      for (final file in _listNamed(copies, _extraName)) ?_readCopy(file),
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  });
}

LocalCopy? _readCopy(File file) {
  final name = _nameOf(file);
  final extra = _extraName.firstMatch(name);
  final day = DateTime.parse(name.substring(7, 17));
  try {
    final copy = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      return (
        file: file,
        savedAt: extra == null
            ? day
            : DateTime(
                day.year,
                day.month,
                day.day,
                int.parse(extra.group(2)!),
                int.parse(extra.group(3)!),
                int.parse(extra.group(4)!),
              ),
        isExtra: extra != null,
        titles:
            copy.select('SELECT count(*) FROM entry').single.values.single
                as int,
      );
    } finally {
      copy.close();
    }
  } on SqliteException {
    return null;
  }
}

String _writeDay(DateTime day) => day.toIso8601String().substring(0, 10);

Directory _openCopies(String folder) =>
    Directory('$folder${Platform.pathSeparator}copies')
      ..createSync(recursive: true);

void _writeNamed(String folder, Directory copies, String name) {
  final copy = _fileNamed(copies, name);
  if (copy.existsSync()) return;

  for (final left in _listNamed(copies, _partName)) {
    left.deleteSync();
  }
  final part = File('${copy.path}.part');
  try {
    _writeCopy(
      '$folder${Platform.pathSeparator}$recordDatabaseName',
      part.path,
    );
    part.renameSync(copy.path);
  } finally {
    // a full disk must not stay full of half a copy
    if (part.existsSync()) part.deleteSync();
  }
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
void _removeOldest(
  Directory copies,
  RegExp kind,
  String newestName,
  int kept, {
  String? keep,
}) {
  final dated = [
    for (final file in _listNamed(copies, kind))
      if (_nameOf(file).compareTo(newestName) <= 0) file,
  ]..sort((a, b) => _nameOf(b).compareTo(_nameOf(a)));
  for (final old in dated.skip(kept)) {
    if (_nameOf(old) == keep) continue;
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
