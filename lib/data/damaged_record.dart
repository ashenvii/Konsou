import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import 'databases.dart';
import 'local_copies.dart';

/// What was done about a damaged list: the time of the copy put back, null
/// when none could be read and the list starts empty.
typedef RecordRepair = ({DateTime? savedAt});

const _waitingName = 'konsou-waiting.db';

/// Checks konsou.db in [folder] before it is opened. A damaged one is set
/// aside as `konsou-damaged-<time>.db`, never deleted, and the newest saved
/// copy that passes the same check takes its place as it is: its changes keep
/// their times, so a sync still brings in what came after it. Null when there
/// was nothing to do.
RecordRepair? restoreDamagedRecord(Directory folder, DateTime now) {
  String at(String name) => '${folder.path}${Platform.pathSeparator}$name';
  final record = File(at(recordDatabaseName));
  final waiting = File(at(_waitingName));
  try {
    if (!record.existsSync()) {
      // the last repair was cut off between its two renames
      if (!waiting.existsSync()) return null;
      final savedAt = waiting.lastModifiedSync();
      _setAside(record.path, at(_nameDamaged(now)));
      waiting.renameSync(record.path);
      return (savedAt: savedAt);
    }
    final copies = listCopyFiles(folder, now);
    // a power cut can leave an empty file, which opens as a new library
    final broken = findDamage(
      record.path,
      (raw) => copies.isNotEmpty && !_holdsList(raw),
    );
    if (!broken) return null;

    DateTime? savedAt;
    for (final copy in copies) {
      // the check runs on a second copy, so the saved one is never touched
      copy.file.copySync(waiting.path);
      if (!findDamage(waiting.path, (raw) => !_holdsList(raw))) {
        savedAt = copy.savedAt;
        break;
      }
    }
    if (savedAt == null && waiting.existsSync()) waiting.deleteSync();
    if (savedAt != null) waiting.setLastModifiedSync(savedAt);
    _setAside(record.path, at(_nameDamaged(now)));
    if (savedAt != null) waiting.renameSync(record.path);
    return (savedAt: savedAt);
  } on FileSystemException {
    // open in another program, or a full disk: everything is still there, and
    // the next start tries again
    return null;
  }
}

bool _holdsList(Database raw) => raw
    .select(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'entry'",
    )
    .isNotEmpty;

String _nameDamaged(DateTime now) {
  final stamp = now.toIso8601String().substring(0, 19).replaceAll(':', '');
  return 'konsou-damaged-${stamp.replaceAll('T', '-')}.db';
}

void _setAside(String path, String kept) {
  for (final ending in databaseFileEndings) {
    final file = File('$path$ending');
    if (file.existsSync()) file.renameSync('$kept$ending');
  }
}
