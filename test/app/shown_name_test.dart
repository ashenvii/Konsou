import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_layer.dart';
import 'package:konsou/detail/streamer_mode.dart';
import 'package:konsou/detail/strip_title.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/screens/detail/earlier_reminder.dart';
import 'package:konsou/screens/detail/strip_card.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';

import '../support/library_rows.dart';
import '../support/pump_widget.dart';
import '../support/render_png.dart' show loadAppFonts;

const _name = 'A name not for a stream';

void main() {
  final row = buildRow('a', name: _name, malId: 1, hasDetails: true);
  const earlier = EarlierTitle(malId: 1, name: _name, isExtra: false);
  Widget card() => LibraryGridCard(
    row: row,
    onOpen: () {},
    onCheck: (_) {},
    onPlus: () {},
    onContextMenu: (_) {},
  );

  final places = <String, (Size, Widget)>{
    'a card': (const Size(180, 420), card()),
    'a card that is its cover alone': (const Size(80, 160), card()),
    'a list row': (
      const Size(700, 80),
      LibraryListRow(
        row: row,
        onOpen: () {},
        onCheck: (_) {},
        onContextMenu: (_) {},
        menu: const SizedBox(),
      ),
    ),
    'a strip': (
      const Size(200, 500),
      const StripCard(
        title: StripTitle(malId: 1, name: _name),
        width: 180,
        state: '',
      ),
    ),
    'the earlier titles line': (
      const Size(700, 120),
      const EarlierReminder(entryId: 'z', titles: [earlier]),
    ),
  };

  // drawn, or only said by a screen reader
  void expectShown(String text, {required bool shown}) {
    final said =
        find.textContaining(text, findRichText: true).evaluate().isNotEmpty ||
        find.bySemanticsLabel(RegExp(text)).evaluate().isNotEmpty;
    expect(said, shown, reason: '"$text"');
  }

  ProviderContainer containerHiding(Set<int> ids) => ProviderContainer.test(
    overrides: [
      coverStoreProvider.overrideWithValue(null),
      hiddenTitlesProvider.overrideWithBuild((ref, notifier) => ids),
    ],
  );

  for (final MapEntry(key: place, value: (size, widget)) in places.entries) {
    testWidgets('Streamer mode takes an adult name off $place', (tester) async {
      await loadAppFonts();
      Future<void> pump(Set<int> hidden) => pumpInWindow(
        tester,
        containerHiding(hidden),
        const Size(1000, 800),
        overlayAtTopLeft(SizedBox.fromSize(size: size, child: widget)),
      );
      await pump({2});
      await tester.pump();
      expectShown(_name, shown: true);
      expectShown(hiddenTitleName, shown: false);

      await tester.pumpWidget(const SizedBox());
      await pump({1});
      await tester.pump();
      expectShown(_name, shown: false);
      expectShown(hiddenTitleName, shown: true);
    });
  }

  testWidgets('and off a toast and its review', (tester) async {
    await loadAppFonts();
    final container = containerHiding({1});
    await pumpInWindow(
      tester,
      container,
      const Size(900, 700),
      overlayAtTopLeft(const ToastLayer()),
    );
    final host = container.read(toastHostProvider.notifier)
      ..show(
        ToastMessage(
          'Completed',
          subject: (name: _name, malId: 1),
          review: const ReviewOffer(entryId: 'z', titles: [earlier]),
        ),
      );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expectShown(_name, shown: false);
    expectShown(hiddenTitleName, shown: true);
    host.setReviewOpen(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expectShown(_name, shown: false);
    host.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });
}
