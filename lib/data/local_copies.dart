import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import 'databases.dart';

const _copiesKept = 7;
const _extraCopiesKept = 3;
const _updateCopiesKept = 1;

final _copyName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}\.db$');
final _extraName = RegExp(
  r'^konsou-(\d{4}-\d{2}-\d{2})-(\d{2})(\d{2})(\d{2})(?:-([a-z]+))?\.db$',
);
// updates come often, so theirs never push out the copy of a real change
final _updateName = RegExp(r'^konsou-\d{4}-\d{2}-\d{2}-\d{6}-update\.db$');
final _changeName = RegExp(
  r'^konsou-\d{4}-\d{2}-\d{2}-\d{6}(-(?!update\.)[a-z]+)?\.db$',
);
final _partName = RegExp(
  r'^konsou-\d{4}-\d{2}-\d{2}(-\d{6}(-[a-z]+)?)?\.db\.part$',
);

/// A change to the whole list, or to Konsou itself, which has a copy saved
/// before it. Its name is in the copy's file name.
enum ListChange { add, join, restore, delete, update }

/// What the library holds now that a copy does not: titles [added] and
/// [removed] since, episodes [watched], and titles [changed] in any other way
/// a person would see (status, score, notes).
typedef CopyChanges = ({int added, int removed, int watched, int changed});

/// A saved copy of the record. A daily one has a date only; [isExtra] marks
/// one made at a moment, [before] a change to the whole list, which older
/// copies do not name. [since] is null when the record cannot be read.
typedef LocalCopy = ({
  File file,
  DateTime savedAt,
  bool isExtra,
  ListChange? before,
  int titles,
  CopyChanges? since,
});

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

/// Saves the record as it is now, next to the daily copies, before [change].
/// The newest three are kept, one for updates, and [keep] with them: the copy that change is
/// about to read.
Future<void> saveExtraCopy(
  Directory folder,
  DateTime now,
  ListChange change, {
  File? keep,
}) {
  final path = folder.path;
  final kept = keep == null ? null : _nameOf(keep);
  return Isolate.run(() {
    final copies = _openCopies(path);
    var time = now;
    // a copy of this second is of an earlier state, so it is not this one
    while (_listNamed(
      copies,
      _extraName,
    ).any((file) => _nameOf(file).startsWith(_stampExtra(time)))) {
      time = time.add(const Duration(seconds: 1));
    }
    final name = '${_stampExtra(time)}-${change.name}.db';
    _writeNamed(path, copies, name);
    if (change == ListChange.update) {
      _removeOldest(copies, _updateName, name, _updateCopiesKept);
    } else {
      _removeOldest(copies, _changeName, name, _extraCopiesKept, keep: kept);
    }
  });
}

String _stampExtra(DateTime time) {
  final clock = [
    for (final part in [time.hour, time.minute, time.second])
      '$part'.padLeft(2, '0'),
  ].join();
  return 'konsou-${_writeDay(time)}-$clock';
}

File _fileNamed(Directory copies, String name) =>
    File('${copies.path}${Platform.pathSeparator}$name');

/// The saved copies, newest first, each against the record as it is now. One
/// that cannot be read is left out.
Future<List<LocalCopy>> listLocalCopies(Directory folder) {
  final path = folder.path;
  return Isolate.run(() {
    final copies = Directory('$path${Platform.pathSeparator}copies');
    if (!copies.existsSync()) return <LocalCopy>[];
    final now = _readTitlesOrNull(
      File('$path${Platform.pathSeparator}$recordDatabaseName'),
    );
    return [
      for (final file in _listNamed(copies, _copyName)) ?_readCopy(file, now),
      for (final file in _listNamed(copies, _extraName)) ?_readCopy(file, now),
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  });
}

/// The files of every saved copy in [folder] with their time, newest first,
/// read or not. One dated after [now] was made by a wrong clock, so it comes
/// last.
List<({File file, DateTime savedAt})> listCopyFiles(
  Directory folder,
  DateTime now,
) {
  final copies = Directory('${folder.path}${Platform.pathSeparator}copies');
  if (!copies.existsSync()) return [];
  final files = [
    for (final kind in [_copyName, _extraName])
      for (final file in _listNamed(copies, kind))
        (file: file, savedAt: _readSavedAt(_nameOf(file))),
  ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  return [
    ...files.where((copy) => !copy.savedAt.isAfter(now)),
    ...files.where((copy) => copy.savedAt.isAfter(now)),
  ];
}

// a daily copy's name has a date only
DateTime _readSavedAt(String name) {
  final day = DateTime.parse(name.substring(7, 17));
  final extra = _extraName.firstMatch(name);
  if (extra == null) return day;
  final [hour, minute, second] = [
    for (final part in [2, 3, 4]) int.parse(extra.group(part)!),
  ];
  return DateTime(day.year, day.month, day.day, hour, minute, second);
}

LocalCopy? _readCopy(File file, Map<String, _Title>? now) {
  final name = _nameOf(file);
  final extra = _extraName.firstMatch(name);
  final titles = _readTitlesOrNull(file);
  if (titles == null) return null;
  return (
    file: file,
    savedAt: _readSavedAt(name),
    isExtra: extra != null,
    before: ListChange.values.asNameMap()[extra?.group(5)],
    titles: titles.length,
    since: now == null ? null : _compare(titles, now),
  );
}

// what a person sees of a title, apart from its name
typedef _Title = ({String status, int watched, int? score, String? notes});

Map<String, _Title>? _readTitlesOrNull(File file) {
  try {
    return _readTitles(file);
  } on SqliteException {
    return null;
  }
}

Map<String, _Title> _readTitles(File file) {
  final record = sqlite3.open(file.path, mode: OpenMode.readOnly);
  try {
    record.execute('PRAGMA busy_timeout = 5000');
    return {
      for (final row in record.select(
        'SELECT entry_id, status, episodes_watched, score, notes FROM entry',
      ))
        row['entry_id'] as String: (
          // the upgrade makes the old status this one
          status: switch (row['status'] as String) {
            'not_interested' => 'dropped',
            final status => status,
          },
          watched: row['episodes_watched'] as int,
          score: row['score'] as int?,
          notes: row['notes'] as String?,
        ),
    };
  } finally {
    record.close();
  }
}

CopyChanges _compare(Map<String, _Title> then, Map<String, _Title> now) {
  var added = 0;
  var watched = 0;
  var changed = 0;
  for (final MapEntry(key: id, value: title) in now.entries) {
    final old = then[id];
    if (old == null) {
      added++;
    } else if (title.watched > old.watched) {
      watched += title.watched - old.watched;
    } else if (title != old) {
      changed++;
    }
  }
  return (
    added: added,
    removed: then.keys.where((id) => !now.containsKey(id)).length,
    watched: watched,
    changed: changed,
  );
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
