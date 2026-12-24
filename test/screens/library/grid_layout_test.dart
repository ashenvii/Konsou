import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/cover_image.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/screens/library/grid_layout.dart';

void main() {
  test('as many columns as fit at the minimum card width and the gap', () {
    // 5 cards of 168 with 4 gaps of 12 is 888
    final layout = GridLayout.forWidth(
      888,
      textScaler: TextScaler.noScaling,
      windowWidth: 1280,
    );
    expect(layout.columns, 5);
    expect(layout.cardWidth, 168);
  });

  test(
    'cards share what is left over, so none is narrower than the minimum',
    () {
      final layout = GridLayout.forWidth(
        1000,
        textScaler: TextScaler.noScaling,
        windowWidth: 1280,
      );
      expect(layout.columns, 5);
      expect(layout.cardWidth, greaterThan(Tokens.gridCardMinWidth));
      expect(
        layout.cardWidth * layout.columns +
            GridLayout.columnGap * (layout.columns - 1),
        closeTo(1000, 0.001),
      );
    },
  );

  test('a narrow window still gets one column, full width', () {
    final layout = GridLayout.forWidth(
      120,
      textScaler: TextScaler.noScaling,
      windowWidth: 1280,
    );
    expect(layout.columns, 1);
    expect(layout.cardWidth, 120);
  });

  test('two rows stand twice as far apart as two cards', () {
    expect(GridLayout.rowGap, GridLayout.columnGap * 2);
  });

  test('two need two minimum widths and a gap', () {
    expect(
      GridLayout.forWidth(
        2 * Tokens.gridCardMinWidth + GridLayout.columnGap,
        textScaler: TextScaler.noScaling,
        windowWidth: 1280,
      ).columns,
      2,
    );
  });

  test('a window under 400 fits cards down to 150, so a small phone gets '
      'two', () {
    const window = 360.0;
    final content = window - 2 * Tokens.space4;
    expect(
      GridLayout.forWidth(
        content,
        textScaler: TextScaler.noScaling,
        windowWidth: window,
      ).columns,
      2,
    );
    // the same width in a wider window keeps the 168 floor
    expect(
      GridLayout.forWidth(
        content,
        textScaler: TextScaler.noScaling,
        windowWidth: Tokens.narrowWindowWidth,
      ).columns,
      1,
    );
  });

  test('a set count holds at every width, the cards growing and shrinking '
      'with the window', () {
    const set = GridDisplay(count: 4, auto: false);
    GridLayout at(double width) => GridLayout.forWidth(
      width,
      textScaler: TextScaler.noScaling,
      windowWidth: 1280,
      display: set,
    );
    expect(at(904).columns, 4);
    expect(at(1800).columns, 4);
    expect(at(1800).cardWidth, greaterThan(at(904).cardWidth));
    expect(at(700).columns, 4);
    expect(at(700).cardWidth, lessThan(at(904).cardWidth));
    expect(at(200).columns, 4);
  });

  test('the card is tall enough for its cover and two lines of text', () {
    final layout = GridLayout.forWidth(
      904,
      textScaler: TextScaler.noScaling,
      windowWidth: 1280,
    );
    expect(layout.cardHeight, greaterThan(CoverImage.heightFor(168)));
  });

  test('Wide fits one across on a phone, three at 1280', () {
    GridLayout at(double window) => GridLayout.forWidth(
      window - 2 * Tokens.space4,
      textScaler: TextScaler.noScaling,
      windowWidth: window,
      display: GridDisplay.start(wide: true),
    );
    expect(at(360).columns, 1);
    expect(at(1280).columns, 3);
  });

  test('every step of the wide count is a real one, in any window', () {
    for (final width in [328.0, 700.0, 1100.0, 1600.0]) {
      for (var count = 1; count <= 6; count++) {
        final layout = GridLayout.forWidth(
          width,
          textScaler: TextScaler.noScaling,
          windowWidth: width,
          display: GridDisplay(count: count, auto: false, wide: true),
        );
        expect(layout.columns, count, reason: '$count at $width');
      }
    }
  });
}
