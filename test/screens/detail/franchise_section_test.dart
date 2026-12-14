import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/key_cap.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/airing_tag.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

WatchOrderRow _row(
  int id,
  String start, {
  bool extra = false,
  bool open = false,
  bool airing = false,
  String? entryId,
}) => WatchOrderRow(
  malId: id,
  name: 'Title $id',
  isExtra: extra,
  isOpenTitle: open,
  isAiring: airing,
  mediaType: 'tv',
  startDate: start,
  entryId: entryId,
  status: entryId == null ? null : EntryStatus.watching,
);

// ten story titles in a chain, the seventh open and the last on the air, and
// one extra
final _order = WatchOrder(
  [
    for (var i = 1; i <= 10; i++)
      _row(
        i,
        '${2000 + i}-01-01',
        open: i == 7,
        airing: i == 10,
        entryId: i == 6 ? 'e6' : null,
      ),
    _row(20, '2003-06-01', extra: true),
  ],
  {
    for (var i = 1; i < 10; i++) i: [i + 1],
  },
);

Future<void> _pump(WidgetTester tester, {ProviderContainer? container}) async {
  tester.view
    ..physicalSize = const Size(1000, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container:
          container ??
          ProviderContainer.test(
            overrides: [coverStoreProvider.overrideWithValue(null)],
          ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          // less motion: the airing lamp is still, so the tree settles
          data: const MediaQueryData(
            size: Size(1000, 2000),
            disableAnimations: true,
          ),
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => SingleChildScrollView(
                  child: FranchiseSection(order: _order, onOpen: (_) {}),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('an edit not saved yet shows on its row at once', (tester) async {
    final container = ProviderContainer.test(
      overrides: [coverStoreProvider.overrideWithValue(null)],
    );
    await _pump(tester, container: container);
    EntryStatus? shown() => tester
        .widget<StatusChip>(
          find.descendant(
            of: find.byKey(const ValueKey(6)),
            matching: find.byType(StatusChip),
          ),
        )
        .status;
    expect(shown(), EntryStatus.watching);
    container
        .read(entryOverridesProvider.notifier)
        .set('e6', EntryStatus.completed, 12);
    await tester.pump();
    expect(shown(), EntryStatus.completed);
  });

  testWidgets('a saved edit reads the list again before its patch goes', (
    tester,
  ) async {
    var reads = 0;
    final container = ProviderContainer.test(
      overrides: [
        coverStoreProvider.overrideWithValue(null),
        watchOrderProvider(7).overrideWith((ref) async {
          reads++;
          return _order;
        }),
      ],
    );
    await _pump(tester, container: container);
    final overrides = container.read(entryOverridesProvider.notifier);
    await tester.runAsync(() => overrides.reread('e6'));
    expect(reads, 1);
    // an entry that is not in the franchise leaves the list alone
    await tester.runAsync(() => overrides.reread('other'));
    expect(reads, 1);
  });

  testWidgets('shows the rows round this title until Show more', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Franchise'), findsOneWidget);
    expect(find.text('11 titles · 1 airing'), findsOneWidget);
    // story order: titles 1 to 10, then the extra; eight from the one before
    // this title, so 1 to 3 are folded away
    expect(find.text('Title 3'), findsNothing);
    expect(find.text('Title 6'), findsOneWidget);
    expect(find.text('3 more'), findsOneWidget);
    expect(find.text('NEXT UP'), findsOneWidget);
    expect(find.byType(AiringTag), findsOneWidget);

    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text('Title 1'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);
    expect(find.byType(KeyCaps), findsOneWidget);
  });

  testWidgets('the open row and the others start their content together', (
    tester,
  ) async {
    await _pump(tester);
    expect(
      tester.getTopLeft(find.text('Title 7')).dx,
      tester.getTopLeft(find.text('Title 6')).dx,
    );
  });

  testWidgets('the open row has no fill of its own: the list highlight rests '
      'on it', (tester) async {
    await _pump(tester);
    await tester.pump(const Duration(milliseconds: 300));
    final wash = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color == Tokens.popWash,
    );
    expect(wash, findsOneWidget);
    final open = tester.getRect(
      find
          .ancestor(of: find.text('Title 7'), matching: find.byType(Container))
          .first,
    );
    expect(tester.getRect(wash).center.dy, closeTo(open.center.dy, 1));
  });

  testWidgets('by story each group has a band with its count, and a folded '
      'window keeps the band of the group it opens in', (tester) async {
    await _pump(tester);
    // titles 1 to 3 are folded away, the window opens inside the story
    expect(find.text('STORY'), findsOneWidget);
    Finder countIn(String band) => find.descendant(
      of: find.ancestor(of: find.text(band), matching: find.byType(Row)).first,
      matching: find.byType(Text),
    );
    expect(tester.widgetList<Text>(countIn('STORY')).map((t) => t.data), [
      'STORY',
      '10',
    ]);
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text('STORY'), findsOneWidget);
    expect(find.text('EXTRAS'), findsOneWidget);
    expect(tester.widgetList<Text>(countIn('EXTRAS')).map((t) => t.data), [
      'EXTRAS',
      '1',
    ]);
    // the band for the extras sits below the last story row
    expect(
      tester.getTopLeft(find.text('EXTRAS')).dy,
      greaterThan(tester.getBottomLeft(find.text('Title 10')).dy),
    );
    expect(find.text('UPCOMING'), findsNothing);
    await tester.tap(find.text('Hide extras'));
    await tester.pumpAndSettle();
    expect(find.text('EXTRAS'), findsNothing);
    expect(find.text('STORY'), findsOneWidget);
  });

  testWidgets('by release date there are no bands', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Release date'));
    await tester.pumpAndSettle();
    expect(find.text('STORY'), findsNothing);
    expect(find.text('EXTRAS'), findsNothing);
  });

  testWidgets('hide extras and the release order are kept', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hide extras'));
    await tester.pumpAndSettle();
    expect(find.text('Title 20'), findsNothing);

    await tester.tap(find.text('Release date'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ordered by release date'), findsOneWidget);
    final saved = await SharedPreferences.getInstance();
    expect(saved.getString('detail.franchise.order'), 'release');
    expect(saved.getBool('detail.franchise.hideExtras'), isTrue);
  });
}
