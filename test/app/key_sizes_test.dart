import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/app_button.dart';
import 'package:konsou/components/choice_key.dart';
import 'package:konsou/components/episode_control.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/components/labelled_key.dart';
import 'package:konsou/components/menu_switcher.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/components/text_action.dart';
import 'package:konsou/components/toggle_chip.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/screens/library/library_display_key.dart';

import '../support/phone_app.dart';

/// Every key a phone shows is one height, whichever part of the app draws it.
void main() {
  const kinds = [
    AppButton,
    ChoiceKey,
    EpisodeControl,
    IconSquareButton,
    LabelledKey,
    MenuSwitcher,
    TextAction,
    ToggleChip,
  ];

  // the heights of the keys on screen, by what draws them
  Set<double> heightsOf(WidgetTester tester) {
    final screen = Offset.zero & tester.view.physicalSize;
    return {
      for (final kind in kinds)
        for (final key
            in find
                .descendant(
                  of: find.byType(kind),
                  matching: find.byType(FlatKey),
                )
                .evaluate())
          // measured on the screen, so one that was shrunk to fit shows
          if (tester.getRect(find.byWidget(key.widget)) case final rect
              when rect.overlaps(screen))
            rect.height.roundToDouble(),
    };
  }

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('the Library, Display and a title at $width', (tester) async {
      final app = await pumpPhoneApp(
        tester,
        size: Size(width, 780),
        rows: sampleRows,
        saved: const {'library.layout': 'list'},
      );
      expect(heightsOf(tester), {Tokens.touchKeyHeight});
      await tester.tap(find.byType(LibraryDisplayKey));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ToggleChip), findsWidgets);
      expect(heightsOf(tester), {Tokens.touchKeyHeight});
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      unawaited(app.router.push(buildTitlePath(7)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(heightsOf(tester), {Tokens.touchKeyHeight});
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('a search row ends in a key as large as a list row\'s', (
    tester,
  ) async {
    final app = await pumpPhoneApp(
      tester,
      size: const Size(360, 780),
      recent: const [
        QuickRow(malId: 2, name: 'Not on the list', line: 'TV'),
        QuickRow(
          entryId: 'a',
          malId: 3,
          name: 'Planned',
          line: 'TV',
          status: EntryStatus.planned,
        ),
      ],
    );
    await app.container.read(quickSearchProvider.notifier).open();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StatusChip), findsNWidgets(2));
    for (final chip in find.byType(StatusChip).evaluate()) {
      final well = find
          .descendant(
            of: find.byWidget(chip.widget),
            matching: find.byType(Container),
          )
          .first;
      expect(tester.getSize(well), const Size.square(Tokens.touchKeyHeight));
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
