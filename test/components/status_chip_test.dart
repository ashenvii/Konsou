import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/library/list_columns.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart' show loadAppFonts;

void main() {
  testWidgets('closed it is the square well alone', (tester) async {
    await pumpWidget(
      tester,
      const Center(child: StatusChip(status: EntryStatus.watching)),
    );
    final size = tester.getSize(find.byType(StatusChip));
    expect(size.width, Tokens.statusChipHeight);
    expect(size.height, Tokens.statusChipHeight);
  });

  testWidgets('open it springs out to the word beside the icon', (
    tester,
  ) async {
    await pumpWidget(
      tester,
      const Center(child: StatusChip(status: EntryStatus.watching)),
    );
    await pumpWidget(
      tester,
      const Center(child: StatusChip(status: EntryStatus.watching, open: true)),
    );
    await tester.pumpAndSettle();
    final width = tester.getSize(find.byType(StatusChip)).width;
    expect(
      width,
      StatusChip.openWidth(EntryStatus.watching, TextScaler.noScaling),
    );
    expect(width, greaterThan(Tokens.statusChipHeight));
    expect(find.text(EntryStatus.watching.label), findsOneWidget);
  });

  testWidgets('a title not on the list says Add and a tap is told', (
    tester,
  ) async {
    var taps = 0;
    await pumpWidget(
      tester,
      Center(child: StatusChip(status: null, onPressed: () => taps++)),
    );
    expect(find.text('Add'), findsOneWidget);
    await tester.tap(find.byType(StatusChip));
    expect(taps, 1);
  });

  testWidgets('the widest open chip fits the Library status column', (
    tester,
  ) async {
    // the real fonts: the column is sized for them
    await loadAppFonts();
    expect(
      StatusChip.widest(TextScaler.noScaling),
      lessThanOrEqualTo(ListColumns.status),
    );
  });

  testWidgets('a chip that only shows says its word once and is no button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpWidget(
      tester,
      const Center(child: StatusChip(status: EntryStatus.watching, open: true)),
    );
    final word = EntryStatus.watching.label;
    expect(
      tester.getSemantics(find.byType(StatusChip)),
      matchesSemantics(label: word),
    );
    await pumpWidget(
      tester,
      Center(
        child: StatusChip(status: EntryStatus.watching, onPressed: () {}),
      ),
    );
    final node = tester.getSemantics(find.byType(StatusChip));
    expect(node.label, word);
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });
}
