import 'dart:convert';

import '../data/databases.dart';
import 'franchise_members.dart';

/// The saved titles of every franchise with a title on the list, by MAL id.
/// [listed] are the MAL ids on the list, which are left out.
Future<Set<int>> readFranchiseTitles(
  Databases databases,
  Set<int> listed,
) async {
  final (:saved, :places) = await readSavedFranchises(databases.record);
  final yours = {for (final id in listed) ?places[id]?.franchiseId};
  return {
    for (final MapEntry(key: id, value: place) in places.entries)
      if (saved.containsKey(id) &&
          !listed.contains(id) &&
          yours.contains(place.franchiseId))
        id,
  };
}

/// The saved MAL answers for [malIds], as MAL gave them.
Future<Map<int, Map<String, dynamic>>> readSavedPages(
  Databases databases,
  Iterable<int> malIds,
) async {
  return {
    for (final row in await databases.details.readMalDetails(malIds))
      row.providerId: {
        ...jsonDecode(row.json) as Map<String, dynamic>,
        'id': row.providerId,
      },
  };
}
