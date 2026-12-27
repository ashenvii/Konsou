import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../data/details_database.dart';

/// One of MAL's lists as it was last fetched.
typedef SavedList = ({List<Map<String, dynamic>> titles, DateTime fetchedAt});

/// The saved list called [name], or null when there is none.
Future<SavedList?> readSavedList(DetailsDatabase details, String name) async {
  final row = await (details.select(
    details.malList,
  )..where((list) => list.name.equals(name))).getSingleOrNull();
  if (row == null) return null;
  return (
    titles: await _decodeAside(row.json),
    fetchedAt: DateTime.fromMillisecondsSinceEpoch(row.fetchedAt),
  );
}

// 500 titles are half a megabyte, read where it cannot hold up a frame
Future<List<Map<String, dynamic>>> _decodeAside(String json) =>
    Isolate.run(() => (jsonDecode(json) as List).cast<Map<String, dynamic>>());

// a season long over is not asked for again
const _keepFor = Duration(days: 30);

/// Saves [titles] as the list called [name], and lets go of lists nobody has
/// asked for in a month.
Future<void> saveList(
  DetailsDatabase details,
  String name,
  List<Map<String, dynamic>> titles, {
  required DateTime now,
}) => details.transaction(() async {
  await details
      .into(details.malList)
      .insertOnConflictUpdate(
        MalListCompanion.insert(
          name: name,
          json: jsonEncode(titles),
          fetchedAt: now.millisecondsSinceEpoch,
        ),
      );
  await (details.delete(details.malList)..where(
        (list) => list.fetchedAt.isSmallerThanValue(
          now.subtract(_keepFor).millisecondsSinceEpoch,
        ),
      ))
      .go();
});
