import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/fold_franchises.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/edit_entry.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/library_screen_app.dart';

/// Finishes the first season for real, so the rows fold anew.
class _Finishing extends FakeEdits {
  var done = false;

  @override
  Future<EditResult> setStatus(String entryId, EntryStatus target) {
    done = true;
    return super.setStatus(entryId, target);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  LibraryEntry entry(
    String id,
    EntryStatus status,
    int changedAt, {
    String startDate = '2020-01-01',
    int? franchise,
  }) => LibraryEntry(
    entryId: id,
    name: id,
    status: status,
    episodesWatched: 11,
    addedAt: 1,
    changedAt: changedAt,
    episodes: 12,
    startDate: startDate,
    franchiseId: franchise,
  );

  for (final tab in [LibraryTab.all, LibraryTab.watching]) {
    testWidgets('finishing a season leaves its franchise where it was, on '
        '${formatLibraryTab(tab)}', (tester) async {
      final edits = _Finishing();
      final rows = <LibraryRow>[];
      void fold() => rows
        ..clear()
        ..addAll(
          foldFranchises([
            entry('b', EntryStatus.watching, 60),
            entry(
              'season 1',
              edits.done ? EntryStatus.completed : EntryStatus.watching,
              edits.done ? 99 : 50,
              franchise: 7,
            ),
            entry(
              'season 2',
              EntryStatus.planned,
              5,
              startDate: '2022-01-01',
              franchise: 7,
            ),
            entry('c', EntryStatus.watching, 40),
          ]),
        );
      fold();
      await pumpLibraryScreen(tester, rows, edits);
      final container = libraryContainer(tester);
      container.read(libraryTabChoiceProvider.notifier).select(tab);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      List<String> order() => [
        for (final card in tester.widgetList<LibraryGridCard>(
          find.byType(LibraryGridCard),
        ))
          card.row.name,
      ];
      expect(order(), ['b', 'season 1', 'c']);

      final edit = editEntry(
        container.read,
        'season 1',
        (actions) => actions.setStatus('season 1', EntryStatus.completed),
      );
      fold();
      container.invalidate(libraryRowsProvider);
      await edit;
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(order(), ['b', 'season 2', 'c']);
    });
  }
}
