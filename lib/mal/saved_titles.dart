import 'package:drift/drift.dart';

import '../data/record_database.dart';
import 'franchise_grouping.dart';

/// A title's saved facts that the franchise code works from.
class SavedTitle {
  SavedTitle(this.title, this.airingStatus, this.endDate, this.fetchedAt);

  final FranchiseTitle title;
  final String? airingStatus;

  /// MAL's end date, year only or year and month for some titles.
  final String? endDate;

  /// When the details were last fetched, in milliseconds.
  final int fetchedAt;
}

/// Every saved title's facts by MAL id, or only [malId]'s; a row without
/// related titles (a search row) is left out.
Future<Map<int, SavedTitle>> readSavedTitles(
  RecordDatabase record, {
  int? malId,
}) async {
  final rows = await record
      .customSelect(
        '''
      SELECT detail.provider_id, detail.media_type, detail.start_date,
             detail.airing_status, detail.fetched_at,
             json_extract(detail.json, '\$.end_date') AS end_date,
             json_extract(relation.value, '\$.node.id') AS relation_id,
             json_extract(relation.value, '\$.relation_type') AS relation_type
      FROM details.detail
      LEFT JOIN json_each(detail.json, '\$.related_anime') AS relation
      WHERE detail.provider = 'mal' AND detail.has_relations
        AND (? IS NULL OR detail.provider_id = ?)
      ''',
        variables: [Variable(malId), Variable(malId)],
      )
      .get();
  final titles = <int, SavedTitle>{};
  for (final row in rows) {
    final id = row.read<int>('provider_id');
    final saved = titles.putIfAbsent(
      id,
      () => SavedTitle(
        FranchiseTitle(
          id: id,
          mediaType: row.readNullable<String>('media_type'),
          startDate: row.readNullable<String>('start_date'),
          relations: [],
        ),
        row.readNullable<String>('airing_status'),
        row.readNullable<String>('end_date'),
        row.read<int>('fetched_at'),
      ),
    );
    final relationId = row.readNullable<int>('relation_id');
    final relationType = row.readNullable<String>('relation_type');
    if (relationId != null && relationType != null) {
      saved.title.relations.add(TitleRelation(relationId, relationType));
    }
  }
  return titles;
}
