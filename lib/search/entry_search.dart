import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/databases.dart';
import '../data/record_database.dart';
import 'title_index.dart';
import 'title_words.dart';
import 'title_tree.dart';

/// A title picked from Quick search: its entry when it was on the list, and
/// its MAL page when it has one.
typedef SearchPick = ({String? entryId, int? malId});

/// How many picks are kept.
const picksKept = 5;

/// Search over the user's own entries, for the Library and Quick search.
/// Titles come from the typo-tolerant tree; notes are not searched.
class EntrySearch {
  EntrySearch(this._databases);

  final Databases _databases;
  TitleTree<TitleKey>? _tree;

  /// Rebuilds the tree from what is saved. Call after entries are added,
  /// renamed or linked.
  Future<void> refresh() async => _tree = await loadTitleTree(_databases);

  /// Entry ids matching [query], best first. Empty until the first refresh.
  List<String> findEntries(String query) => [
    for (final hit in _tree?.find(query) ?? const <TitleHit<TitleKey>>[])
      ?hit.key.entryId,
  ];

  /// The ids of the entries [findEntries] would give, in no order, for the
  /// Library's Find, which only filters its rows.
  Set<String> matchingEntries(String query) => {
    for (final key in _tree?.findKeys(query) ?? const <TitleKey>{})
      ?key.entryId,
  };

  /// What [typed] reads as after each word is corrected from the titles Konsou
  /// has seen, or null when that is what was typed or nothing can be told.
  String? correctedQuery(String typed) {
    final tree = _tree;
    if (tree == null) return null;
    final corrected = tree.correctQuery(typed);
    if (corrected.isEmpty || corrected == foldWords(typed).join(' ')) {
      return null;
    }
    return corrected;
  }

  static const _picksKey = 'quick_search_picks';

  /// The titles picked from Quick search, newest first.
  Future<List<SearchPick>> findPicks() async {
    final saved = await _databases.record.readSetting(_picksKey);
    if (saved == null) return [];
    return [
      for (final pick in jsonDecode(saved) as List)
        (
          entryId: (pick as Map)['entry'] as String?,
          malId: pick['mal'] as int?,
        ),
    ];
  }

  /// Puts [pick] first, once, keeping the [picksKept] newest. They stay on
  /// this device: the setting is not one Drive sync carries.
  Future<void> addPick(SearchPick pick) async {
    bool same(SearchPick other) =>
        (pick.entryId != null && other.entryId == pick.entryId) ||
        (pick.malId != null && other.malId == pick.malId);
    final picks = [
      pick,
      for (final other in await findPicks())
        if (!same(other)) other,
    ].take(picksKept);
    final record = _databases.record;
    await record
        .into(record.setting)
        .insertOnConflictUpdate(
          SettingCompanion.insert(
            key: _picksKey,
            value: jsonEncode([
              for (final pick in picks)
                {'entry': pick.entryId, 'mal': pick.malId},
            ]),
          ),
        );
  }

  /// Forgets every pick.
  Future<void> removePicks() => (_databases.record.delete(
    _databases.record.setting,
  )..where((row) => row.key.equals(_picksKey))).go();

  /// [malIds] without the pages one of the user's entries already uses, so a
  /// MAL result never repeats a row from the list.
  Future<List<int>> dropListed(List<int> malIds) async {
    if (malIds.isEmpty) return [];
    final marks = malIds.map((_) => '?').join(',');
    final rows = await _databases.record
        .customSelect(
          "SELECT provider_id FROM entry_reference "
          "WHERE provider = 'mal' AND provider_id IN ($marks)",
          variables: [for (final id in malIds) Variable.withInt(id)],
        )
        .get();
    final listed = {for (final row in rows) row.read<int>('provider_id')};
    return [
      for (final id in malIds)
        if (!listed.contains(id)) id,
    ];
  }
}
