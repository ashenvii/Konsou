import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../data/databases.dart';
import '../data/generate_id.dart';
import '../import/import_old_list.dart';
import '../library/entry_status.dart';
import '../sync/local_record.dart';
import '../sync/sync_record.dart';
import 'list_file_refused.dart';
import 'mal_list.dart';

/// A list read from a file, not yet added. [names] holds the names of linked
/// titles by entry id, which a record leaves out, and [unread] counts the
/// titles that could not be read.
typedef ListFile = ({SyncRecord record, Map<String, String> names, int unread});

/// Reads any list Konsou can bring in: a MyAnimeList export (zipped or not), a
/// full backup, or the old app's export, Drive file or database.
Future<ListFile> readListFile(Uint8List bytes, DateTime now) async {
  final content = _unzip(bytes);
  if (_startsWith(content, _databaseStart)) {
    return _readThroughScratch((scratch, folder) async {
      final file = File('${folder.path}${Platform.pathSeparator}chosen.db');
      await file.writeAsBytes(content);
      return importOldDatabase(file, scratch);
    });
  }
  final text = utf8
      .decode(content, allowMalformed: true)
      .replaceFirst('\uFEFF', '')
      .trimLeft();
  if (text.startsWith('<')) return _buildFromMal(readMalList(text), now);
  if (text.startsWith('[')) {
    return _readThroughScratch((scratch, _) => importExportJson(text, scratch));
  }
  final Object? parsed;
  try {
    parsed = jsonDecode(text);
  } on FormatException {
    throw ListFileRefused(
      text.startsWith('{"format"') ? RefusedFile.cutOff : RefusedFile.notAList,
    );
  }
  if (parsed is! Map || parsed['entries'] is! List) {
    throw ListFileRefused(RefusedFile.notAList);
  }
  if (!parsed.containsKey('format')) {
    return _readThroughScratch((scratch, _) => importDriveList(text, scratch));
  }
  try {
    return (
      record: SyncRecord.fromJson(text),
      names: const <String, String>{},
      unread: 0,
    );
  } on NewerFormat {
    throw ListFileRefused(RefusedFile.newerKonsou);
  } on FormatException {
    throw ListFileRefused(RefusedFile.notAList);
  }
}

/// Reads the database of the old Konsou in [file], which is only read.
Future<ListFile> readOldDatabase(File file) =>
    _readThroughScratch((scratch, _) => importOldDatabase(file, scratch));

final _databaseStart = ascii.encode('SQLite format 3');

bool _startsWith(Uint8List bytes, List<int> start) {
  if (bytes.length < start.length) return false;
  for (var i = 0; i < start.length; i++) {
    if (bytes[i] != start[i]) return false;
  }
  return true;
}

Uint8List _unzip(Uint8List bytes) {
  if (!_startsWith(bytes, const [0x1f, 0x8b])) return bytes;
  try {
    return Uint8List.fromList(gzip.decode(bytes));
  } on FormatException {
    throw ListFileRefused(RefusedFile.cutOff);
  }
}

/// Lets the old app's importer fill an empty pair of databases, and reads the
/// record out of them.
Future<ListFile> _readThroughScratch(
  Future<ImportReport> Function(Databases scratch, Directory folder) import,
) async {
  final folder = await Directory.systemTemp.createTemp('konsou_list_file');
  try {
    final scratch = await openDatabases(folder);
    try {
      final report = await import(scratch, folder);
      return (
        record: await readLocalRecord(scratch.record),
        names: await readEntryNames(scratch.record),
        unread: report.rowsSkipped,
      );
    } on ImportRefused {
      throw ListFileRefused(RefusedFile.notAList);
    } finally {
      await scratch.close();
    }
  } finally {
    await folder.delete(recursive: true);
  }
}

ListFile _buildFromMal(MalList list, DateTime now) {
  final time = now.millisecondsSinceEpoch;
  final entries = <Row>[];
  final completions = <Row>[];
  final names = <String, String>{};
  for (final title in list.titles) {
    final id = generateId();
    names[id] = title.name;
    entries.add(
      orderColumns({
        'entry_id': id,
        'status': title.status.value,
        'episodes_watched': title.episodesWatched,
        'score': title.score,
        'notes': title.notes,
        'added_at': time,
        'started_at': title.startedAt?.millisecondsSinceEpoch,
        'progress_changed_at': time,
        'score_changed_at': title.score == null ? 0 : time,
        'notes_changed_at': title.notes == null ? 0 : time,
        'link_changed_at': time,
        'references': [
          {'provider': 'mal', 'provider_id': title.malId},
        ],
      }, entryColumns),
    );
    final hasFinished =
        title.status == EntryStatus.completed ||
        title.status == EntryStatus.rewatching;
    if (!hasFinished) continue;
    final finishedAt = title.finishedAt;
    for (var watch = 0; watch <= title.rewatches; watch++) {
      completions.add(
        orderColumns({
          'entry_id': id,
          'watch_number': watch,
          'completed_at': (finishedAt ?? now).millisecondsSinceEpoch,
          'episodes_watched': title.totalEpisodes ?? title.episodesWatched,
          // MAL keeps one finish date, so only one watch can have it
          'is_estimated':
              watch == 0 && finishedAt != null && title.finishIsExact ? 0 : 1,
        }, completionColumns),
      );
    }
  }
  return (
    record: SyncRecord(entries: entries, completions: completions),
    names: names,
    unread: list.unread,
  );
}
