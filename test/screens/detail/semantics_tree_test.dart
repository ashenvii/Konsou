import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/detail_app.dart';
import '../../support/pump_widget.dart';
import '../../support/semantics_spy.dart';

void main() {
  SemanticsSpyBinding();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    orphans.clear();
  });

  testWidgets('opening and closing More sends no node without a parent', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    setWindow(tester, const Size(1200, 800));
    await pushInApp(
      tester,
      buildTitlePath(frierenId),
      (router) => detailApp(
        router,
        page: DetailPageData(details: frierenDetails(), entry: frierenEntry),
      ),
    );
    spyStep = 'push';
    await tester.pumpAndSettle();
    spyStep = 'open';
    await tester.tap(find.bySemanticsLabel('More').first);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    spyStep = 'close';
    await tester.tapAt(const Offset(5, 790));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    handle.dispose();
    expect(orphans, isEmpty);
  });
}
