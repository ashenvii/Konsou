import '../data/record_database.dart';

/// One entry as it was at a moment: its row and its finished watches, and in
/// a whole copy also what else a removal takes with it.
class EntryCopy {
  const EntryCopy(
    this.entry,
    this.watches, {
    this.beside,
    this.sameTitle = const {},
  });

  final Entry entry;
  final List<Completion> watches;

  /// The rows of the other tables that hang on the entry, by table. Null
  /// when the copy is not whole: such a copy cannot bring the entry back.
  final Map<String, List<Map<String, Object?>>>? beside;

  /// In a whole copy, every entry of its MAL title at that moment, itself
  /// included: any other found later was added since.
  final Set<String> sameTitle;

  /// The same copy once entries came back under new ids, [ids] by the old.
  EntryCopy follow(Map<String, String> ids) {
    final entryId = ids[entry.entryId] ?? entry.entryId;
    return EntryCopy(
      entry.copyWith(entryId: entryId),
      [for (final watch in watches) watch.copyWith(entryId: entryId)],
      beside: beside,
      sameTitle: {for (final id in sameTitle) ids[id] ?? id},
    );
  }
}

/// Entries as they were at a moment, by entry id: null for one that was not
/// on the list.
typedef EntryCopies = Map<String, EntryCopy?>;

/// What of an entry an edit can change.
enum EntryPart { status, episodes, startDate, score, notes, watches }

/// The parts that differ between two copies of one entry. A finished watch
/// is told by its number, since one put back can carry another time.
Set<EntryPart> findChangedParts(EntryCopy a, EntryCopy b) {
  String numbers(EntryCopy copy) =>
      ([for (final watch in copy.watches) watch.watchNumber]..sort()).join(' ');
  return {
    if (a.entry.status != b.entry.status) EntryPart.status,
    if (a.entry.episodesWatched != b.entry.episodesWatched) EntryPart.episodes,
    if (a.entry.startedAt != b.entry.startedAt) EntryPart.startDate,
    if (a.entry.score != b.entry.score) EntryPart.score,
    if (a.entry.notes != b.entry.notes) EntryPart.notes,
    if (numbers(a) != numbers(b)) EntryPart.watches,
  };
}

/// The entries that are not the same in both, by id.
List<String> findChangedEntries(EntryCopies before, EntryCopies after) => [
  for (final MapEntry(key: entryId, value: was) in before.entries)
    if (switch ((was, after[entryId])) {
      (null, null) => false,
      (final was?, final now?) => findChangedParts(was, now).isNotEmpty,
      _ => true,
    })
      entryId,
];

/// What putting entries back did. Entries changed since by something else
/// are left alone and are in none of these.
class PutBack {
  const PutBack({
    required this.saved,
    required this.removed,
    required this.renamed,
  });

  /// Each entry changed or brought back, as it was saved, with its MAL title.
  final List<({Entry entry, int? malId})> saved;

  /// The entries taken off the list.
  final List<String> removed;

  /// The new id of each entry brought back, by the id it had: a removal is
  /// final for its id, on every device.
  final Map<String, String> renamed;

  bool get isEmpty => saved.isEmpty && removed.isEmpty;
}
