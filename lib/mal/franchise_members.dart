import '../data/record_database.dart';
import 'franchise_grouping.dart';
import 'saved_titles.dart';

/// A franchise's titles, with the saved facts they were grouped from.
class FranchiseMembers {
  const FranchiseMembers(this.saved, this.places, this.members);

  final Map<int, SavedTitle> saved;
  final Map<int, FranchisePlace> places;

  final List<FranchiseTitle> members;
}

/// Every saved title and its place in a franchise, read and grouped on a
/// short-lived isolate: with several thousand saved it would hold up a frame.
Future<({Map<int, SavedTitle> saved, Map<int, FranchisePlace> places})>
readSavedFranchises(RecordDatabase record) => record.computeWithDatabase(
  connect: RecordDatabase.new,
  computation: (record) async {
    final saved = await readSavedTitles(record);
    return (
      saved: saved,
      places: groupFranchises(saved.values.map((title) => title.title)),
    );
  },
);

/// The franchise a title is in, or null when it is in none.
Future<FranchiseMembers?> readFranchiseMembers(
  RecordDatabase record,
  int malId,
) async {
  final (:saved, :places) = await readSavedFranchises(record);
  final franchise = places[malId]?.franchiseId;
  if (franchise == null) return null;
  return FranchiseMembers(
    saved,
    places,
    sortByStart([
      for (final title in saved.values)
        if (places[title.title.id]?.franchiseId == franchise) title.title,
    ]),
  );
}
