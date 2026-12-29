import 'package:drift/drift.dart';

import '../data/databases.dart';
import '../library/earlier_titles.dart';
import '../library/entry_status.dart';
import '../library/load_library.dart';
import '../library/title_language.dart';
import '../mal/franchise_members.dart';

const _skipped = {EntryStatus.completed, EntryStatus.rewatching};

/// The earlier titles in an entry's watch order, for the review after a finish.
Future<List<EarlierTitle>> findEarlierTitles(
  Databases databases,
  String entryId,
  TitleLanguage language,
) async {
  final record = databases.record;
  final malId = await record.readMalId(entryId);
  if (malId == null) return [];

  final franchise = await readFranchiseMembers(record, malId);
  if (franchise == null) return [];
  final FranchiseMembers(:saved, :places, :members) = franchise;
  final position = members.indexWhere((title) => title.id == malId);
  if (position <= 0) return [];

  final before = members.sublist(0, position);
  final malIds = [for (final title in before) title.id];
  final onList = await readEntriesOnPages(record, malIds);
  final names = await readTitleFacts(
    record,
    malIds,
    language,
    now: DateTime.now(),
  );

  final earlier = <EarlierTitle>[];
  for (final title in before) {
    final entry = onList[title.id];
    if (entry != null && _skipped.contains(entry.status)) continue;
    if (saved[title.id]?.airingStatus == 'not_yet_aired') continue;
    if (saved[title.id]?.airingStatus == 'currently_airing') continue;
    earlier.add(
      EarlierTitle(
        malId: title.id,
        entryId: entry?.entryId,
        name: names[title.id]?.name ?? '',
        isExtra: places[title.id]?.isExtra ?? false,
        mediaType: title.mediaType,
        startDate: title.startDate,
        episodes: names[title.id]?.episodes,
        status: entry?.status.value,
      ),
    );
  }
  // stories first, each group already in release order
  return [
    ...earlier.where((title) => !title.isExtra),
    ...earlier.where((title) => title.isExtra),
  ];
}

/// The earlier titles kept for later from [entryId]'s review that are still
/// not on the list; any status there answers for one.
Future<List<EarlierTitle>> readEarlierReminders(
  Databases databases,
  String entryId,
  TitleLanguage language,
) async {
  final record = databases.record;
  final kept = {
    for (final alert
        in await (record.select(record.alert)..where(
              (alert) =>
                  alert.entryId.equals(entryId) &
                  alert.type.equals('earlier_unmarked'),
            ))
            .get())
      alert.relatedProviderId,
  };
  if (kept.isEmpty) return const [];
  return [
    for (final title in await findEarlierTitles(databases, entryId, language))
      if (title.status == null && kept.contains(title.malId)) title,
  ];
}
