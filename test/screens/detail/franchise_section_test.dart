import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/key_cap.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/screens/detail/airing_tag.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

WatchOrderRow _row(
  int id,
  String start, {
  bool extra = false,
  bool open = false,
  bool airing = false,
}) => WatchOrderRow(
  malId: id,
  name: 'Title $id',
  isExtra: extra,
  isOpenTitle: open,
  isAiring: airing,
  mediaType: 'tv',
  startDate: start,
);

// ten story titles in a chain, the seventh open and the last on the air, and
// one extra
final _order = WatchOrder(
  [
    for (var i = 1; i <= 10; i++)
      _row(i, '${2000 + i}-01-01', open: i == 7, airing: i == 10),
    _row(20, '2003-06-01', extra: true),
  ],
  {
    for (var i = 1; i < 10; i++) i: [i + 1],
  },
);

Future<void> _pump(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1000, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [coverStoreProvider.overrideWithValue(null)],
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
