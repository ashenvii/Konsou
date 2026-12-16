import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/details_database.dart';
import 'package:konsou/data/record_database.dart';

/// Saves one title's details the way a fetch would, with only the fields the
/// detail tests read. With [entryId] the title is also on the list, as
/// [status] with [watched] episodes.
Future<void> addTitle(
  Databases databases,
  int malId,
  String? start, {
  String type = 'tv',
  String airing = 'finished_airing',
  int episodes = 12,
  double? score,
  String? english,
  List<Map<String, Object?>> relations = const [],
  bool full = false,
  int fetchedAt = 1,
  String? entryId,
  String status = 'watching',
  int watched = 0,
}) async {
  await addDetail(
    databases,
    malId,
    jsonEncode({
      'id': malId,
      'title': 'Title $malId',
      'alternative_titles': {'en': english ?? '', 'ja': ''},
      'media_type': type,
      'start_date': start,
      'status': airing,
      'num_episodes': episodes,
      'mean': ?score,
      'related_anime': relations,
    }),
    fetchedAt: fetchedAt,
    full: full,
  );
  if (entryId == null) return;
  await addEntry(
    databases,
    entryId,
    malId: malId,
    status: status,
    watched: watched,
  );
}

/// Saves a title the way a MAL search answers: everything but the related
/// titles, which a search cannot carry.
Future<void> addSearchRow(
  Databases databases,
  int malId,
  String? start, {
  int fetchedAt = 1,
}) => addDetail(
  databases,
  malId,
  jsonEncode({
    'id': malId,
    'title': 'Title $malId',
    'media_type': 'tv',
    'start_date': start,
    'status': 'finished_airing',
    'num_episodes': 12,
    'synopsis': 'A synopsis.',
  }),
  fetchedAt: fetchedAt,
);

/// Saves [json] as title [malId]'s MAL details, as a fetch would, over any
/// saved before.
Future<void> addDetail(
  Databases databases,
  int malId,
  String json, {
  int fetchedAt = 1,
  bool full = false,
}) => databases.details
    .into(databases.details.detail)
    .insertOnConflictUpdate(
      DetailCompanion.insert(
        provider: 'mal',
        providerId: malId,
        fetchedAt: fetchedAt,
        isFull: Value(full),
        json: json,
      ),
    );

/// How the second title of [addStory] is saved.
enum Sequel { fetched, searched, unsaved }

/// Saves a story of two titles: title 1 from 2019, and its sequel title 2
/// from 2020, saved as [sequel] says.
Future<void> addStory(
  Databases databases, {
  Sequel sequel = Sequel.fetched,
  double? score,
  String? english,
}) async {
  await addTitle(
    databases,
    1,
    '2019-01-01',
    score: score,
    english: english,
    relations: [relate(2, 'sequel')],
  );
  switch (sequel) {
    case Sequel.fetched:
      await addTitle(
        databases,
        2,
        '2020-01-01',
        relations: [relate(1, 'prequel')],
      );
    case Sequel.searched:
      await addSearchRow(databases, 2, '2020-01-01');
    case Sequel.unsaved:
  }
}

/// Notes title [malId] as gone from MAL, checked at [checkedAt].
Future<void> addGonePage(Databases databases, int malId, {int checkedAt = 1}) =>
    databases.details
        .into(databases.details.gonePage)
        .insert(
          GonePageCompanion.insert(
            provider: 'mal',
            providerId: malId,
            checkedAt: checkedAt,
          ),
        );

/// A relation as MAL lists it. [node] adds what the short field list carries
/// about the other title.
Map<String, Object?> relate(
  int malId,
  String type, {
  Map<String, Object?> node = const {},
}) => {
  'node': {'id': malId, ...node},
  'relation_type': type,
};

/// Puts an entry on the list, linked to MAL title [malId] when given, with
/// [json] saved as that title's details.
Future<void> addEntry(
  Databases databases,
  String entryId, {
  int? malId,
  String status = 'watching',
  int watched = 0,
  String? name,
  int? score,
  int changedAt = 1,
  String? json,
}) async {
  final record = databases.record;
  await record
      .into(record.entry)
      .insert(
        EntryCompanion.insert(
          entryId: entryId,
          name: Value(name),
          status: status,
          episodesWatched: Value(watched),
          score: Value(score),
          addedAt: 1,
          progressChangedAt: changedAt,
        ),
      );
  if (malId == null) return;
  await record
      .into(record.entryReference)
      .insert(
        EntryReferenceCompanion.insert(
          entryId: entryId,
          provider: 'mal',
          providerId: malId,
        ),
      );
  if (json != null) await addDetail(databases, malId, json);
}
