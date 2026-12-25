import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/kofi_logo.dart';

import '../support/pump_widget.dart';

void main() {
  testWidgets('it keeps its own shape and says nothing', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpWidget(tester, const KofiLogo(height: 202));
    expect(tester.getSize(find.byType(KofiLogo)), const Size(738, 202));
    expect(
      find.semantics.byPredicate((node) => node.label != ''),
      findsNothing,
    );
    semantics.dispose();
  });
}
