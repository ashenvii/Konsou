import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/redraw_everything.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/solid_icon_button.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/screens/library/library_grid_card.dart';

import '../support/discover_rows.dart';
import '../support/phone_app.dart';
import '../support/quick_panel.dart';

/// A page changed over while it is open has to look exactly like the page
/// opened in the new colors, or some widget kept an old one.
void main() {
  const pc = (Size(1280, 800), EdgeInsets.zero, false);
  const up = (Size(360, 780), EdgeInsets.only(top: 24, bottom: 16), true);
  const side = (
    Size(780, 360),
    EdgeInsets.only(left: 24, top: 24, bottom: 16),
    true,
  );
  const settle = Duration(milliseconds: 900);

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(settle);
    }
  }

  Future<List<int>> draw(
    WidgetTester tester, {
    required (Size, EdgeInsets, bool) on,
    required Palette from,
    required Palette to,
    required Map<String, Object> saved,
    required Future<void> Function(WidgetTester tester, PhoneApp app) open,
  }) async {
    Tokens.palette = from;
    // the falling petals and the cat are left to luck, and stand still so
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final (size, bars, touch) = on;
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      touch: touch,
      rows: sampleRows,
      saved: saved,
      forYou: buildForYou(),
      lists: buildDiscoverLists(),
    );
    await open(tester, app);
    await wait(tester);
    if (from != to) {
      Tokens.palette = to;
      redrawEverything();
    }
    await wait(tester);
    final pixels = await tester.runAsync(() async {
      final page = app.shot.currentContext!.findRenderObject()!;
      final image = await (page as RenderRepaintBoundary).toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return bytes!.buffer.asUint8List();
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    return pixels!;
  }

  void page(
    String name,
    (Size, EdgeInsets, bool) on,
    Future<void> Function(WidgetTester tester, PhoneApp app) open, {
    Map<String, Object> saved = const {'library.layout': 'grid'},
  }) => testWidgets('$name changes over whole', (tester) async {
    addTearDown(() => Tokens.palette = Palette.dark);
    Future<List<int>> of(Palette from, Palette to) =>
        draw(tester, on: on, from: from, to: to, saved: saved, open: open);
    final white = await of(Palette.white, Palette.white);
    final dark = await of(Palette.dark, Palette.dark);
    expect(_differing(white, dark), greaterThan(1000));
    expect(
      _differing(await of(Palette.dark, Palette.white), white),
      0,
      reason: 'dark to white',
    );
    expect(
      _differing(await of(Palette.white, Palette.dark), dark),
      0,
      reason: 'white to dark',
    );
  });

  Future<void> Function(WidgetTester, PhoneApp) go(String path) =>
      // done only once the page is left, so not waited for
      (tester, app) async => unawaited(app.router.push(path));

  for (final layout in ['grid', 'wide', 'list']) {
    page(
      'the library as $layout',
      pc,
      (tester, app) async {},
      saved: {'library.layout': layout},
    );
  }
  page('a title', pc, go('/title/7'));
  page('settings', pc, go('/settings'));
  page('support', pc, go('/support'));
  page('discover', pc, (tester, app) async => app.router.go('/discover'));
  page('the filters', pc, (tester, app) async {
    app.container.read(libraryFilterOpenProvider.notifier).toggle();
  });
  page('quick search', pc, (tester, app) async {
    await app.container.read(quickSearchProvider.notifier).open();
  });
  page('a toast', pc, (tester, app) async {
    app.container
        .read(toastHostProvider.notifier)
        .show(
          ToastMessage(
            'Completed',
            undo: () async {},
            subject: (name: 'Sousou no Frieren', malId: 1),
            rateEntryId: 'a',
            rating: 8,
          ),
        );
  });

  for (final (way, on) in [('up', up), ('side', side)]) {
    page('a phone $way', on, (tester, app) async {});
    page('a phone title $way', on, go('/title/7'));
    page('a phone support $way', on, go('/support'));
    page(
      'a phone discover $way',
      on,
      (tester, app) async => app.router.go('/discover'),
    );
    page(
      'a phone menu $way',
      on,
      (tester, app) => tester.tap(find.bySemanticsLabel('Menu')),
    );
    page(
      'a phone quick panel $way',
      on,
      (tester, app) => tester.longPress(find.byType(LibraryGridCard).first),
    );
  }

  // dark words on the dark dim could not be read
  testWidgets('a row lifted over the dim stays light in white', (tester) async {
    addTearDown(() => Tokens.palette = Palette.dark);
    var spot = Offset.zero;
    final pixels = await draw(
      tester,
      on: pc,
      from: Palette.white,
      to: Palette.white,
      saved: const {'library.layout': 'list'},
      open: (tester, app) async {
        // near the row's foot, clear of its words and of the panel
        spot = Offset(
          700,
          tester.getCenter(find.text('Mushoku Tensei')).dy + 30,
        );
        await rightClick(tester, 'Mushoku Tensei');
      },
    );
    expect(_redAt(pixels, spot, pc.$1), greaterThan(200));
    expect(_redAt(pixels, const Offset(700, 760), pc.$1), lessThan(150));
  });

  testWidgets('the close key on the night of support stays dark', (
    tester,
  ) async {
    addTearDown(() => Tokens.palette = Palette.dark);
    var spot = Offset.zero;
    final pixels = await draw(
      tester,
      on: up,
      from: Palette.white,
      to: Palette.white,
      saved: const {},
      open: (tester, app) async {
        unawaited(app.router.push('/support'));
        await wait(tester);
        // beside the X, inside the key
        spot =
            tester.getTopLeft(find.byType(SolidIconButton)) +
            const Offset(12, 20);
      },
    );
    expect(_redAt(pixels, spot, up.$1), lessThan(100));
  });

  testWidgets('scroll and typed words stay', (tester) async {
    addTearDown(() => Tokens.palette = Palette.dark);
    final app = await pumpPhoneApp(
      tester,
      size: pc.$1,
      touch: false,
      rows: sampleRows,
      saved: const {'library.layout': 'list'},
    );
    app.container.read(libraryFindChoiceProvider.notifier).open();
    await wait(tester);
    await tester.enterText(find.byType(EditableText).last, 'o');
    await tester.pump();
    Tokens.palette = Palette.white;
    redrawEverything();
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).last)
          .controller
          .text,
      'o',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });
}

int _redAt(List<int> pixels, Offset at, Size size) =>
    pixels[(at.dy.round() * size.width.round() + at.dx.round()) * 4];

int _differing(List<int> a, List<int> b) {
  expect(a.length, b.length);
  var count = 0;
  for (var i = 0; i < a.length; i += 4) {
    if (a[i] != b[i] || a[i + 1] != b[i + 1] || a[i + 2] != b[i + 2]) count++;
  }
  return count;
}
