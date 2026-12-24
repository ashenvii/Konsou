import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/update_providers.dart';
import 'package:konsou/screens/settings/update_row.dart';

import '../../support/render_png.dart' show loadAppFonts;
import '../../support/settings_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<List<String>> show(WidgetTester tester, UpdateStatus? update) async {
    final page = await pumpSettings(
      tester,
      size: const Size(1232, 2400),
      update: update,
    );
    // the page's clock stops with it
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
    return page.calls;
  }

  testWidgets('a ready version has a key that restarts', (tester) async {
    final calls = await show(
      tester,
      const UpdateStatus(UpdatePhase.ready, version: '1.0.1'),
    );
    expect(find.textContaining('Version 1.0.1 is ready'), findsOneWidget);
    await tester.tap(find.text('Restart now'));
    await tester.pump();
    expect(calls, ['restart']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('looks again after a failure, not while busy', (tester) async {
    final calls = await show(tester, const UpdateStatus(UpdatePhase.failed));
    await tester.tap(find.text('Check now'));
    await tester.pump();
    expect(calls, ['check for updates']);
    await tester.pumpWidget(const SizedBox.shrink());
    await show(
      tester,
      const UpdateStatus(UpdatePhase.downloading, version: '1.0.1'),
    );
    expect(find.text('Check now'), findsNothing);
    expect(find.text('Downloading'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a Konsou that does not update itself has no row', (
    tester,
  ) async {
    await show(tester, null);
    expect(find.byType(UpdateRow), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
