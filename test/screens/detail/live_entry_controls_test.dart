import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/components/labelled_key.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/live_entry_controls.dart';
import 'package:konsou/screens/detail/your_score.dart';

import '../../support/pump_widget.dart';
import '../../support/render_png.dart';
import '../../support/test_services.dart';

void main() {
  testWidgets('a press shows on the bar and its score key though the map '
      'could not read the saved entries', (tester) async {
    const entry = TitleEntry(
      entryId: 'a',
      status: EntryStatus.watching,
      episodesWatched: 4,
      finishedWatches: [],
      score: 8,
    );
    final container = await openUnreadMap(tester);
    await loadAppFonts();
    await pumpInWindow(
      tester,
      container,
      const Size(1000, 400),
      const LiveEntryControls(
        entry: entry,
        score: YourScore(entry: entry),
      ),
    );
    int watched() =>
        tester.widget<EntryControls>(find.byType(EntryControls)).watched;
    String score() => tester
        .widget<LabelledKey>(
          find.descendant(
            of: find.byType(YourScore),
            matching: find.byType(LabelledKey),
          ),
        )
        .label;
    // the page's own copy
    expect((watched(), score()), (4, '8'));

    container.read(shownEntryProvider.notifier)
      ..press('a', EntryStatus.watching, 5)
      ..pressScore('a', 9);
    await tester.pump();

    expect((watched(), score()), (5, '9'));
  });
}
