import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/list_columns.dart';

LibraryRow _row() => const LibraryRow(
  current: LibraryEntry(
    entryId: 'a',
    name: 'Frieren',
    status: EntryStatus.watching,
    episodesWatched: 4,
    addedAt: 0,
    changedAt: 0,
    score: 9,
    malId: 1,
    hasDetails: true,
    episodes: 12,
    mediaType: 'tv',
    startDate: '2023-09-29',
  ),
  entryIds: ['a'],
  addedAt: 0,
  changedAt: 0,
);

Future<double> _nameTop(
  WidgetTester tester,
  Set<TitleProperty> shown,
  RowHeight height, {
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(1100, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(1100, 600),
            textScaler: TextScaler.linear(scale),
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 1100,
              child: LibraryListRow(
                row: _row(),
                onOpen: () {},
                onCheck: (_) {},
                onContextMenu: (_) {},
                menu: const SizedBox(width: 36, height: 36),
                columns: ListColumns(
                  ListDisplay(shown: shown, rowHeight: height),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return tester.getTopLeft(find.text('Frieren')).dy;
}

void main() {
  const base = {
    TitleProperty.status,
    TitleProperty.episodes,
    TitleProperty.malScore,
    TitleProperty.yourScore,
  };
  for (final height in RowHeight.values) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('the name keeps its place when Type becomes a column, '
          '${height.name} at $scale', (tester) async {
        final without = await _nameTop(tester, base, height, scale: scale);
        final withType = await _nameTop(
          tester,
          {...base, TitleProperty.type},
          height,
          scale: scale,
        );
        expect(withType, without);
      });
    }
  }
}
