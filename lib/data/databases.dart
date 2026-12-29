import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'details_database.dart';
import 'record_database.dart';

/// The record's file name in the app's data folder.
const recordDatabaseName = 'konsou.db';

/// konsou.db and details.db, opened together.
class Databases {
  Databases(this.record, this.details, {this.detailsRebuilt = false});

  final RecordDatabase record;
  final DetailsDatabase details;

  /// details.db failed its check at open and was started again empty.
  final bool detailsRebuilt;

  Future<void> close() async {
    await record.close();
    await details.close();
  }
}

/// Joins `entry` to its MAL reference, named `reference`. Goes after JOIN, or
/// LEFT JOIN to keep entries with none.
const malReferenceJoin =
    "entry_reference reference ON reference.entry_id = entry.entry_id "
    "AND reference.provider = 'mal'";

/// Joins a `reference` to its MAL details, named `detail`. Goes after JOIN, or
/// LEFT JOIN to keep entries with none.
const malDetailJoin =
    "details.detail detail ON detail.provider = 'mal' "
    "AND detail.provider_id = reference.provider_id";

/// Joins a `detail` to its kept medium cover, named `cover`, while it is still
/// the picture MAL gives. The end of a link does not count (`isSamePicture`).
/// Goes after JOIN, or LEFT JOIN to keep details with none.
const malCoverJoin =
    "details.cover cover ON cover.provider = 'mal' "
    "AND cover.provider_id = detail.provider_id AND cover.size = 'medium' "
    "AND rtrim(cover.url, $_linkEnding) "
    "= rtrim(detail.cover_medium_url, $_linkEnding)";

const _linkEnding = "'.abcdefghijklmnopqrstuvwxyz'";

/// Every entry with its MAL reference and details where it has them, for
/// FROM.
const entryWithMalDetails =
    'entry LEFT JOIN $malReferenceJoin LEFT JOIN $malDetailJoin';

/// Opens konsou.db and details.db in [folder]. The record connection has
/// details.db attached as `details`, so one query can read both files.
Future<Databases> openDatabases(Directory folder) async {
  final separator = Platform.pathSeparator;
  final recordFile = File('${folder.path}$separator$recordDatabaseName');
  final detailsPath = '${folder.path}${separator}details.db';

  final detailsRebuilt = discardBrokenDetails(detailsPath);
  final details = DetailsDatabase(
    NativeDatabase.createInBackground(
      File(detailsPath),
      setup: (raw) {
        _setUp(raw);
        // refetchable only: a power cut can lose the last commits, never the
        // file
        raw.execute('PRAGMA synchronous = NORMAL');
      },
    ),
  );
  // the tables must exist before the record connection attaches the file
  await details.customSelect('SELECT 1').get();

  final record = RecordDatabase(
    NativeDatabase.createInBackground(
      recordFile,
      setup: (raw) {
        _setUp(raw);
        raw.execute('ATTACH DATABASE ? AS details', [detailsPath]);
        // per connection and per schema, so the attached copy needs it too
        raw.execute('PRAGMA details.synchronous = NORMAL');
      },
    ),
  );
  await record.customSelect('SELECT 1').get();
  return Databases(record, details, detailsRebuilt: detailsRebuilt);
}

/// Runs [use] on a pair of databases in a folder [name]d for the job, both
/// gone after it. With [copyOf] the record starts as a copy of that file.
Future<T> openScratch<T>(
  String name,
  Future<T> Function(Databases scratch, Directory folder) use, {
  File? copyOf,
}) async {
  final folder = await Directory.systemTemp.createTemp(name);
  try {
    await copyOf?.copy(
      '${folder.path}${Platform.pathSeparator}$recordDatabaseName',
    );
    final scratch = await openDatabases(folder);
    try {
      return await use(scratch, folder);
    } finally {
      await scratch.close();
    }
  } finally {
    await folder.delete(recursive: true);
  }
}

/// details.db holds only what can be fetched again, so a copy that fails the
/// database's own check is deleted (with its side files) and rebuilt, instead
/// of leaving the Library unreadable. Returns true when it was discarded. The
/// record, konsou.db, is never touched.
bool discardBrokenDetails(String path) {
  if (!File(path).existsSync()) return false;
  if (!findDamage(path, (_) => false)) return false;
  try {
    for (final suffix in databaseFileEndings) {
      final file = File('$path$suffix');
      if (file.existsSync()) file.deleteSync();
    }
  } on FileSystemException {
    // another process still has it open; leave it for the next start
    return false;
  }
  return true;
}

/// The endings of a database's files, the side files first: a wal left beside
/// a new file would be read into it.
const databaseFileEndings = ['-wal', '-shm', ''];

/// Whether the database at [path] fails its own check, or [alsoBroken] finds
/// it so. A locked or busy file is in use, not broken.
bool findDamage(String path, bool Function(Database raw) alsoBroken) {
  try {
    final raw = sqlite3.open(path);
    try {
      final faults = [
        for (final row in raw.select('PRAGMA quick_check'))
          if ('${row.values.first}' case final fault
              when fault != 'ok' && !_oddValue.hasMatch(fault))
            fault,
      ];
      return faults.isNotEmpty || alsoBroken(raw);
    } finally {
      raw.close();
    }
  } on SqliteException catch (error) {
    return _damageCodes.contains(error.resultCode);
  }
}

// the check also names a value a column's rules would refuse now; the file
// itself is sound then
final _oddValue = RegExp('constraint failed in|^NULL value in');

// sqlite's corrupt and not-a-database codes
const _damageCodes = {11, 26};

void _setUp(Database raw) {
  // two connections write details.db: its own and the record's attached copy
  raw.execute('PRAGMA busy_timeout = 5000');
  raw.execute('PRAGMA journal_mode = WAL');
  raw.execute('PRAGMA foreign_keys = ON');
}
