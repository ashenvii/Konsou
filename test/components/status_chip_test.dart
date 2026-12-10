import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('a title on the list shows its status in the chip', (
    tester,
  ) async {
    await pumpWidget(
      tester,
      StatusChip(
        status: EntryStatus.watching,
        highlighted: false,
        onPressed: () {},
      ),
    );
    expect(find.text(EntryStatus.watching.label), findsOneWidget);
    expect(find.text('+ Add'), findsNothing);
  });

  testWidgets('+ Add is the same size and a tap on it is told', (tester) async {
    var taps = 0;
    await pumpWidget(
      tester,
      StatusChip(status: null, highlighted: false, onPressed: () => taps++),
    );
    final size = tester.getSize(find.byType(StatusChip));
    expect(size.width, Tokens.statusChipWidth);
    expect(size.height, Tokens.statusChipHeight);
    await tester.tap(find.byType(StatusChip));
    expect(taps, 1);
  });
}
