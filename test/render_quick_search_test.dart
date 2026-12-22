import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/main.dart';
import 'package:konsou/search/entry_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_widget.dart';
import 'support/render_png.dart';
import 'support/test_services.dart';

// Quick search over the Library, so the two can be looked at side by side:
// Recent, results and a search with nothing in it
void main() {
  final shots = Platform.environment['KONSOU_SHOTS'];
  late Databases databases;
  late Directory folder;

  const titles = [
    ('Sousou no Frieren', 'watching', 9, 9),
    (
      'Kaguya-sama wa Kokurasetai: Tensai-tachi no Renai Zunousen S3', //
      'completed', 13, 10,
    ),
    ('One Piece', 'rewatching', 1071, null),
    ('Shingeki no Kyojin', 'dropped', 5, 3),
    ('Look Back', 'plan_to_watch', 0, null),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({'library.layout': 'list'});
    folder = Directory.systemTemp.createTempSync('konsou_render_search');
    databases = await openDatabases(folder);
    final record = databases.record;
    for (final (index, title) in titles.indexed) {
      final (name, status, watched, score) = title;
      await record
          .into(record.entry)
          .insert(
            EntryCompanion.insert(
              entryId: 'e$index',
              status: status,
              addedAt: index,
              progressChangedAt: index,
              name: Value(name),
              episodesWatched: Value(watched),
              score: Value(score),
            ),
          );
      await EntrySearch(databases).addPick((entryId: 'e$index', malId: null));
    }
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  for (final (name, size, typed) in const [
    ('recent_1600', Size(1600, 860), ''),
    ('typed_1600', Size(1600, 860), 'k'),
    ('none_1600', Size(1600, 860), 'zzzz'),
    ('typed_760', Size(760, 860), 'k'),
  ]) {
    testWidgets('render quick search, $name', (tester) async {
      await loadAppFonts();
      mockWindowBounds(size);
      setWindow(tester, size);
      final key = GlobalKey();
      final router = buildRouter();
      addTearDown(router.dispose);
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            servicesProvider.overrideWithValue(
              buildOfflineServices(databases, folder),
            ),
          ],
          child: RepaintBoundary(
            key: key,
            child: KonsouApp(router: router),
          ),
        ),
      );
      await tester.pump(Timings.windowRestoreSettle);
      await settle();
      if (name == 'recent_1600') {
        await capturePng(tester, key, '$shots/search_closed_1600.png');
      }
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle();
      if (typed.isNotEmpty) {
        await tester.enterText(find.byType(EditableText).last, typed);
        await settle();
      }
      await capturePng(tester, key, '$shots/search_$name.png');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    }, skip: shots == null);
  }
}
