import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../backup/add_list.dart';
import '../backup/list_file.dart';
import '../backup/list_file_refused.dart';
import '../data/databases.dart';
import '../import/import_old_list.dart';
import '../net/log.dart';
import 'toast_words.dart';

const _doneKey = 'oldList.done';
const _failedKey = 'oldList.failed';

/// The old Konsou's database on this PC, null when there is none.
File? findOldList() {
  final roaming = Platform.environment['APPDATA'];
  if (!Platform.isWindows || roaming == null) return null;
  final file = File('$roaming\\com.konsou.app\\konsou.db');
  return file.existsSync() ? file : null;
}

/// Brings the list in [oldList] into a library that never held anything, so
/// an update from the old Konsou opens with everything there. Done once: a
/// library emptied later stays empty. After a failure its titles are added to
/// what the library holds by then. [oldList] is only read. Returns what to
/// say about it, null when there is nothing to say.
Future<ToastWords?> addOldList(Databases databases, File? oldList) async {
  if (oldList == null) return null;
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_doneKey) ?? false) return null;
    ToastWords? words;
    try {
      final report = await importOldDatabase(oldList, databases);
      log(
        'data',
        'old list brought over: ${report.entries} titles, '
            '${report.completions} watches, ${report.rowsSkipped} skipped',
      );
      words = report.entries == 0 ? null : formatOldListAdded(report.entries);
    } on ImportRefused catch (refused) {
      log('data', 'old list left: ${refused.reason}');
      if (preferences.getBool(_failedKey) ?? false) {
        words = await _joinOldList(databases, oldList);
      }
    }
    await preferences.setBool(_doneKey, true);
    return words;
  } catch (error, stack) {
    logError('data', 'the old list was not brought over', error, stack);
    // a damaged preferences file cannot say if the list came over before
    if (preferences == null) return null;
    await preferences.setBool(_failedKey, true);
    return oldListFailedToast;
  }
}

Future<ToastWords?> _joinOldList(Databases databases, File oldList) async {
  try {
    final counts = await addList(
      databases,
      await readOldDatabase(oldList),
      asked: false,
    );
    log('data', 'old list added: ${counts.added} new, ${counts.kept} kept');
    return counts.added == 0 ? null : formatOldListAdded(counts.added);
  } on ListFileRefused {
    return null;
  }
}
