import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/cover_view.dart';
import 'package:konsou/app/lit_cover.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/components/picture_fade.dart';
import 'package:konsou/components/skeleton.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/covers/cover_store.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/mal/request_gate.dart';

import '../support/detail_rows.dart';

void main() {
  group('the cover provider', () {
    late Directory folder;
    late Databases databases;
    late List<String> asked;
    late CoverStore store;

    setUp(() async {
      folder = Directory.systemTemp.createTempSync('konsou_cover_view');
      databases = await openDatabases(folder);
      asked = [];
      store = CoverStore(
        databases: databases,
        folder: Directory('${folder.path}/covers'),
        client: MockClient((request) async {
          asked.add(request.url.toString());
          return http.Response.bytes(
            [1, 2, 3],
            200,
            headers: {'content-type': 'image/webp'},
          );
        }),
        gate: RequestGate(wait: (_) async {}),
      );
      await addDetail(
        databases,
        1,
        '{"main_picture": {"medium": '
        '"https://cdn.myanimelist.net/images/anime/1/1.webp", '
        '"large": "https://cdn.myanimelist.net/images/anime/1/1l.webp"}}',
      );
    });

    tearDown(() async {
      await databases.close();
      folder.deleteSync(recursive: true);
    });

    ProviderContainer containerWith(CoverStore? coverStore) {
      final container = ProviderContainer(
        overrides: [coverStoreProvider.overrideWithValue(coverStore)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('a cover is fetched once, then read from the device', () async {
      final container = containerWith(store);
      // a card on screen listens; a provider nobody listens to is dropped,
      // and with it any fetch still waiting in the queue
      container.listen(
        coverFileProvider(1, CoverSize.medium),
        (previous, next) {},
      );
      final first = await container.read(
        coverFileProvider(1, CoverSize.medium).future,
      );
      expect(first, isNotNull);
      expect(asked, hasLength(1));
      container.invalidate(coverFileProvider(1, CoverSize.medium));
      await container.read(coverFileProvider(1, CoverSize.medium).future);
      expect(asked, hasLength(1));
    });

    test('a title with no details has no cover and asks nothing', () async {
      final container = containerWith(store);
      expect(
        await container.read(coverFileProvider(2, CoverSize.medium).future),
        isNull,
      );
      expect(asked, isEmpty);
    });

    test('a cover the pool drops is fetched again when shown', () async {
      Future<void> keepLarge() async {
        await store.fetchCover(1, CoverSize.large, lane: Lane.screen);
      }

      await keepLarge();
      final container = containerWith(store);
      container.listen(largeCoverProvider(1), (_, _) {});
      final kept = await container.read(largeCoverProvider(1).future);
      expect(kept!.existsSync(), isTrue);
      expect(asked, hasLength(1));

      kept.deleteSync();
      await store.forgetMissingFiles();
      await pumpEventQueue();
      expect(
        container.read(keptCoversProvider).value,
        isNot(contains((1, CoverSize.large))),
      );
      final again = await container.read(largeCoverProvider(1).future);
      expect(again!.existsSync(), isTrue);
      expect(asked, hasLength(2));
    });

    test('a kept large cover on show is noted for the pool', () async {
      await store.fetchCover(1, CoverSize.large, lane: Lane.screen);
      final details = databases.details;
      await details.customStatement('UPDATE cover SET shown_at = 1');
      final container = containerWith(store);
      container.listen(largeCoverProvider(1), (_, _) {});
      await container.read(largeCoverProvider(1).future);
      await store.saveShown();
      final row = await details.select(details.cover).getSingle();
      expect(row.shownAt, greaterThan(1));
    });

    test('without a store there is no cover', () async {
      final container = containerWith(null);
      expect(
        await container.read(coverFileProvider(1, CoverSize.medium).future),
        isNull,
      );
    });
  });

  group('the view', () {
    Widget around(ProviderContainer container, Widget child) =>
        UncontrolledProviderScope(
          container: container,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(data: const MediaQueryData(), child: child),
          ),
        );

    Widget app(ProviderContainer container, int? malId) =>
        around(container, CoverView(malId: malId, width: 40));

    testWidgets('shows the cover once it has come in', (tester) async {
      final folder = Directory.systemTemp.createTempSync('konsou_cover_view');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
      final container = ProviderContainer(
        overrides: [
          coverStoreProvider.overrideWithValue(null),
          coverFileProvider(
            1,
            CoverSize.medium,
          ).overrideWith((ref) async => file),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container, 1));
      expect(find.byType(Image), findsNothing);
      await tester.pump();
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('a kept cover is drawn with no fetch and no skeleton', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('konsou_cover_view');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
      var fetched = 0;
      final notes = _Kept(file);
      final container = ProviderContainer(
        overrides: [
          keptCoversProvider.overrideWith(() => notes),
          coverFileProvider(1, CoverSize.medium).overrideWith((ref) async {
            fetched++;
            return null;
          }),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container, 1));
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(Skeleton), findsNothing);
      expect(fetched, 0);
      expect(notes.shown, {(1, CoverSize.medium)});
    });

    testWidgets('a cover with no address looks again when details come in', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('konsou_cover_view');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/7.webp')..writeAsBytesSync([1, 2, 3]);
      final pings = StreamController<void>.broadcast();
      addTearDown(pings.close);
      // no address to fetch from until the details are in
      var detailsIn = false;
      final container = ProviderContainer(
        overrides: [
          keptCoversProvider.overrideWith(_Empty.new),
          screenDataChangedProvider.overrideWith((ref) => pings.stream),
          coverFileProvider(
            7,
            CoverSize.medium,
          ).overrideWith((ref) async => detailsIn ? file : null),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container, 7));
      await tester.pump();
      await tester.pump();
      expect(find.byType(Image), findsNothing);

      detailsIn = true;
      pings.add(null);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('Streamer mode blanks an adult title at once, and only that', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('konsou_cover_view');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/1.webp')..writeAsBytesSync([1, 2, 3]);
      final look = PictureLook(file: file, width: 2, height: 3, rows: const []);
      final container = ProviderContainer(
        overrides: [
          hiddenTitlesProvider.overrideWith(_Hidden.new),
          keptCoversProvider.overrideWith(() => _Kept(file)),
          largeCoverProvider(1).overrideWith((ref) async => file),
          pictureLookProvider(file.path).overrideWith((ref) async => look),
          artLightProvider(
            file.path,
            Palette.dark,
          ).overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);
      final hidden = container.read(hiddenTitlesProvider.notifier) as _Hidden;
      // [live] is off for a page that another one covers
      Future<void> pump({bool live = true}) => tester.pumpWidget(
        around(
          container,
          TickerMode(
            enabled: live,
            child: const Row(
              children: [
                CoverView(malId: 1, width: 40),
                SizedBox(
                  width: 200,
                  height: 100,
                  child: LitCover(malId: 1, artWidth: 60),
                ),
              ],
            ),
          ),
        ),
      );
      final cover = find.descendant(
        of: find.byType(CoverView),
        matching: find.byType(Image),
      );
      final lit = find.byType(PictureFade);

      await pump();
      await tester.pump();
      expect(cover, findsOneWidget);
      expect(lit, findsOneWidget);

      hidden.show({2});
      await tester.pump();
      expect(cover, findsOneWidget);
      expect(lit, findsOneWidget);

      hidden.show({1});
      await tester.pump();
      expect(cover, findsNothing);
      expect(find.byType(Skeleton), findsNothing);
      expect(lit, findsNothing);

      hidden.show({});
      await tester.pump();
      expect(cover, findsOneWidget);

      // back from Settings it is gone in the first frame
      await pump(live: false);
      hidden.show({1});
      await tester.pump();
      await pump();
      expect(cover, findsNothing);
      expect(lit, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('an entry not linked yet shows the blank cover', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(app(container, null));
      expect(find.byType(Image), findsNothing);
    });
  });
}

class _Kept extends KeptCovers {
  _Kept(this.file);

  final File file;
  final shown = <(int, CoverSize)>{};

  @override
  void noteShown(int malId, CoverSize size) => shown.add((malId, size));

  @override
  Future<Map<(int, CoverSize), File>> build() async => {
    (1, CoverSize.medium): file,
  };
}

class _Hidden extends HiddenTitles {
  @override
  Future<Set<int>> build() async => {};

  void show(Set<int> hidden) => state = AsyncData(hidden);
}

class _Empty extends KeptCovers {
  @override
  Future<Map<(int, CoverSize), File>> build() async => {};
}
