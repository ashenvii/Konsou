import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../data/local_copies.dart';
import '../net/log.dart';

/// Saves today's copy of the record in [folder]. A failure is one log line
/// with a code only, and the app goes on without a copy.
Future<void> startDailyCopy(Directory folder, DateTime today) async {
  try {
    await saveDailyCopy(folder, today);
  } catch (error) {
    final reason = switch (error) {
      SqliteException(:final extendedResultCode) =>
        'sqlite $extendedResultCode',
      FileSystemException(:final osError) => 'file ${osError?.errorCode}',
      _ => '${error.runtimeType}',
    };
    log('data', 'daily copy failed: $reason');
  }
}
