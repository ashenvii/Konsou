import '../data/databases.dart';
import '../library/entry_status.dart';
import 'mal_list.dart';

/// Why a title is not in the MyAnimeList file.
enum LeftOutReason { notLinked, samePage }

/// A title the MyAnimeList file could not hold.
typedef LeftOutTitle = ({String name, LeftOutReason reason});

/// A MyAnimeList file: its text, how many titles it holds and the ones left
/// out.
typedef MalExport = ({String text, int written, List<LeftOutTitle> leftOut});

/// The whole list as a file MyAnimeList can import. MAL has one row per page,
/// so when two titles share a page the one changed last goes in.
Future<MalExport> exportMalList(Databases databases) async {
  final rows = await databases.record.customSelect('''
    SELECT entry.*, reference.provider_id AS mal_id,
      COALESCE(detail.title, entry.name, '') AS file_name,
      COALESCE(entry.name, detail.title, '') AS shown_name,
      detail.episodes AS total,
      (SELECT count(*) FROM completion
        WHERE completion.entry_id = entry.entry_id) AS watches,
      (SELECT completed_at FROM completion
        WHERE completion.entry_id = entry.entry_id AND watch_number = 0
          AND NOT is_estimated) AS finished_at
    FROM $entryWithMalDetails
    ORDER BY entry.updated_at DESC, entry.entry_id
  ''').get();
  final titles = <int, MalTitle>{};
  final leftOut = <LeftOutTitle>[];
  for (final row in rows) {
    final malId = row.read<int?>('mal_id');
    if (malId == null || titles.containsKey(malId)) {
      leftOut.add((
        name: row.read<String>('shown_name'),
        reason: malId == null
            ? LeftOutReason.notLinked
            : LeftOutReason.samePage,
      ));
      continue;
    }
    final watches = row.read<int>('watches');
    titles[malId] = MalTitle(
      malId: malId,
      name: row.read<String>('file_name'),
      status: EntryStatus.parse(row.read<String>('status')),
      totalEpisodes: row.read<int?>('total'),
      episodesWatched: row.read<int>('episodes_watched'),
      score: row.read<int?>('score'),
      startedAt: _readTime(row.read<int?>('started_at')),
      // an estimated date is not one the user gave, so it stays home
      finishedAt: _readTime(row.read<int?>('finished_at')),
      rewatches: watches > 1 ? watches - 1 : 0,
      notes: row.read<String?>('notes'),
    );
  }
  leftOut.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return (
    text: writeMalList(titles.values.toList()),
    written: titles.length,
    leftOut: leftOut,
  );
}

DateTime? _readTime(int? milliseconds) => milliseconds == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(milliseconds);
