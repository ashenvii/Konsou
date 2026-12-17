import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/secure_token_store.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/components/heading_switcher.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/main.dart';
import 'package:konsou/screens/library/caption_funnel.dart';
import 'package:konsou/screens/library/filter_field_panel.dart';
import 'package:konsou/screens/library/filter_panel.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

/// Uses the Library's filters in the real window on a copy of a data folder:
/// every field in the Filter panel, a value picked in each, Your score
/// stepped, a year typed, the panel closed on the rows, both layouts, a
/// narrow and a phone wide window. Any overflow or exception fails it. Run from the repo root:
///
/// flutter test integration_test/library_filter_probe_test.dart -d windows
///   --dart-define=KONSOU_PERF_DATA=(a copied folder)
const _dataFolder = String.fromEnvironment('KONSOU_PERF_DATA');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('the filters in use on the real list', (tester) async {
    expect(_dataFolder, isNotEmpty, reason: 'KONSOU_PERF_DATA is not set');
    SharedPreferences.setMockInitialValues({'flutter.library.layout': 'grid'});
    await windowManager.ensureInitialized();
    await windowManager.setSize(const Size(1400, 900));
    final folder = Directory(_dataFolder);
    final services = Services(
      databases: await openDatabases(folder),
      coversFolder: Directory('${folder.path}${Platform.pathSeparator}covers'),
      keys: const Keys(
        malClientId: 'offline',
        googleClientId: '',
        googleClientSecret: '',
      ),
      client: MockClient((request) async => http.Response('', 503)),
      tokenStore: SecureTokenStore(),
      openBrowser: (url) async => false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(services)],
        child: KonsouApp(router: buildRouter()),
      ),
    );
    final rows = find.byWidgetPredicate(
      (widget) => widget is LibraryListRow || widget is LibraryGridCard,
    );
    for (var i = 0; i < 300 && rows.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(rows, findsWidgets);
    final report = <String, Object>{};

    Future<void> wait([int ms = 350]) =>
        tester.pump(Duration(milliseconds: ms));
    String count() =>
        tester
            .widget<HeadingSwitcher>(find.byType(HeadingSwitcher).first)
            .count ??
        '';
    final panel = find.byType(FilterPanel);
    // a field's row reads its name, then what is set
    Finder fieldRow(FilterField field) => find.descendant(
      of: panel,
      matching: find.bySemanticsLabel(RegExp('^${formatFilterField(field)}, ')),
    );
    Future<void> escape() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await wait();
    }

    Future<void> openPanel() async {
      if (panel.evaluate().isEmpty) {
        await tester.tap(find.byType(LibraryFilterKey));
        await wait();
      }
    }

    // opens a field under its row, scrolled into view first
    Future<void> openField(FilterField field) async {
      await openPanel();
      await tester.ensureVisible(fieldRow(field));
      await wait(100);
      await tester.tap(fieldRow(field));
      await wait();
    }

    report['all'] = count();
    // a value in each field of picked values, then cleared
    for (final field in FilterField.values) {
      if (isRangeFilter(field)) continue;
      await openField(field);
      final values = find.descendant(
        of: find.byType(FilterFieldPanel),
        matching: find.byType(Pressable),
      );
      if (values.evaluate().isNotEmpty) {
        await tester.tap(values.first);
        await wait();
      }
      report[formatFilterField(field)] = count();
      await tester.tap(
        find.descendant(of: panel, matching: find.text('Clear all')),
      );
      await wait();
      // shut the field again, so the next opens under its own row
      await tester.tap(fieldRow(field));
      await wait();
    }

    // Your score stepped from both ends, then Unrated only
    await openField(FilterField.yourScore);
    for (final label in ['Raise From', 'Raise From', 'Lower To']) {
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is IconSquareButton && widget.label == label,
        ),
      );
      await wait(100);
    }
    report['your score 3 to 9'] = count();
    await tester.tap(find.text('Unrated only'));
    await wait();
    report['unrated'] = count();
    await tester.tap(fieldRow(FilterField.yourScore));
    await wait();

    // a year typed past the list's end, then MAL score from 8
    await openField(FilterField.year);
    await tester.enterText(find.byType(EditableText).first, '1900');
    await wait();
    await tester.enterText(find.byType(EditableText).last, '2010');
    await wait();
    report['year to 2010'] = count();
    await openField(FilterField.malScore);
    await tester.enterText(find.byType(EditableText).first, '8');
    await wait();
    report['and mal 8 up'] = count();

    // a click on the rows closes the panel and opens nothing
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.tapAt(Offset(size.width / 4, size.height - 40));
    await wait();
    expect(panel, findsNothing);

    // the list keeps the filters; its captions have the funnels
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is Pressable &&
            (widget.label?.endsWith('tap to switch') ?? false),
      ),
    );
    await wait(600);
    report['list'] = count();
    report['funnels'] = find.byType(CaptionFunnel).evaluate().length;
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      mouse.hover(tester.getCenter(find.byType(CaptionFunnel).first)),
    );
    await wait();

    // narrower windows: columns drop, the panel keeps every field; a phone
    // wide one has the sheet
    for (final width in [900.0, 640.0, 420.0]) {
      await windowManager.setSize(Size(width, 900));
      await wait(800);
      await openPanel();
      report['funnels at $width'] = find
          .byType(CaptionFunnel)
          .evaluate()
          .length;
      report['fields at $width'] = [
        for (final field in FilterField.values)
          if (fieldRow(field).evaluate().isNotEmpty) field,
      ].length;
      await escape();
    }
    await windowManager.setSize(const Size(1400, 900));
    await wait(800);
    binding.reportData = report;
    // ignore: avoid_print
    print('PROBE $report');
  });
}
