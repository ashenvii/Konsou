import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/details_database.dart';

/// Saves MAL answers to `detail`: each replaces the [fields] it was asked for and keeps the rest.
Future<void> saveDetails(
  DetailsDatabase details,
  List<Map<String, dynamic>> answers, {
  required String fields,
  required DateTime savedAt,
  bool isFull = false,
  bool keepFetchedAt = false,
}) => details.transaction(() async {
  // the sub-fields in braces belong to the field before them
  final askedFields = fields
      .replaceAll(RegExp(r'\{[^{}]*\}'), '')
      .split(',')
      .toSet();
  final malIds = {for (final answer in answers) answer['id'] as int};
  final savedRows = {
    for (final row
        in await (details.select(details.detail)..where(
              (row) => row.provider.equals('mal') & row.providerId.isIn(malIds),
            ))
            .get())
      row.providerId: row,
  };
  for (final answer in answers) {
    final malId = answer['id'] as int;
    final savedRow = savedRows[malId];
    final keptFields = savedRow == null
        ? const <String, dynamic>{}
        : jsonDecode(savedRow.json) as Map<String, dynamic>;
    await details
        .into(details.detail)
        .insertOnConflictUpdate(
          DetailCompanion.insert(
            provider: 'mal',
            providerId: malId,
            fetchedAt: keepFetchedAt && savedRow != null
                ? savedRow.fetchedAt
                : savedAt.millisecondsSinceEpoch,
            json: jsonEncode({
              for (final MapEntry(:key, :value) in keptFields.entries)
                if (!askedFields.contains(key)) key: value,
              ...answer,
            }),
            isFull: Value(isFull || (savedRow?.isFull ?? false)),
          ),
        );
  }
  await (details.delete(details.gonePage)..where(
        (gone) => gone.provider.equals('mal') & gone.providerId.isIn(malIds),
      ))
      .go();
});
