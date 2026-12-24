import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/measure_text.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/screens/library/caption_funnel.dart';
import 'package:konsou/screens/library/list_columns.dart';

import '../../support/render_png.dart';

void main() {
  // the widths are kept until the fonts change, which the binding reports
  TestWidgetsFlutterBinding.ensureInitialized();

  const scales = [1.0, 1.25, 1.5, 2.0];

  const every = ListColumns(ListDisplay(shown: {...TitleProperty.values}));

  test('columns drop one at a time, in order, only while the name needs the '
      'room, and the name keeps a card width while any column is left', () {
    for (final scale in scales) {
      final textScaler = TextScaler.linear(scale);
      for (var width = 300.0; width <= 2000; width++) {
        final kept = every.columnsFor(width, textScaler);
        final dropped = ListColumns.dropOrder
            .where((property) => !kept.contains(property))
            .toList();
        // what went is the front of the order
        expect(
          dropped,
          ListColumns.dropOrder.take(dropped.length).toList(),
          reason: '$width wide at ${scale}x',
        );
        final room = width - every.besideName(textScaler, columns: kept);
        if (kept.isNotEmpty) {
          expect(room, greaterThanOrEqualTo(Tokens.gridCardMinWidth));
        }
        // and no more went than the name needed
        if (dropped.isNotEmpty) {
          final back = {...kept, dropped.last};
          expect(
            width - every.besideName(textScaler, columns: back),
            lessThan(Tokens.gridCardMinWidth),
            reason: '$width wide at ${scale}x',
          );
        }
      }
    }
  });

  test('a wide row keeps every column', () {
    const scaler = TextScaler.linear(1);
    final edge = every.besideName(scaler) + Tokens.gridCardMinWidth;
    expect(every.columnsFor(edge, scaler), {...TitleProperty.values});
    expect(
      every.columnsFor(edge - 1, scaler),
      isNot(contains(TitleProperty.year)),
    );
    expect(every.columnsFor(edge - 1, scaler), contains(TitleProperty.type));
  });

  test('larger text moves the switch to a wider row', () {
    final small = const ListColumns().besideName(const TextScaler.linear(1));
    final large = const ListColumns().besideName(const TextScaler.linear(1.5));
    expect(large, greaterThan(small));
  });

  test('what a wide row has over goes between the columns, and the name stops '
      'growing', () {
    const scaler = TextScaler.linear(1);
    const columns = ListColumns();
    final shown = columns.display.shown;
    final beside = columns.besideName(scaler);
    double nameAt(double width) =>
        width -
        beside -
        columns.spareFor(width, scaler, shown) * (shown.length + 1);
    // a row with nothing over keeps its columns close
    expect(columns.spareFor(beside + 400, scaler, shown), 0);
    expect(nameAt(beside + 400), 400);
    for (final width in [1500.0, 1900.0, 2500.0]) {
      expect(columns.spareFor(width, scaler, shown), greaterThan(0));
      expect(
        nameAt(width),
        inInclusiveRange(
          ListColumns.nameWidest,
          ListColumns.nameWidest + shown.length + 1,
        ),
      );
    }
  });

  test('a column turned off gives its width back to the name', () {
    const all = ListColumns(ListDisplay(shown: {...TitleProperty.values}));
    const fewer = ListColumns(ListDisplay(shown: {TitleProperty.episodes}));
    const scaler = TextScaler.linear(1);
    expect(
      all.besideName(scaler) - fewer.besideName(scaler),
      [
        TitleProperty.status,
        TitleProperty.malScore,
        TitleProperty.yourScore,
        TitleProperty.type,
        TitleProperty.year,
      ].fold<double>(
        0,
        (sum, property) =>
            sum + ListColumns.gap + ListColumns.widthOf(property, scaler),
      ),
    );
  });

  test('every column has room for its caption centred with a funnel either '
      'side, at every text size', () {
    for (final scale in scales) {
      final scaler = TextScaler.linear(scale);
      for (final property in TitleProperty.values) {
        if (property == TitleProperty.status) continue;
        final room = ListColumns.widthOf(property, scaler);
        expect(
          room,
          greaterThanOrEqualTo(
            ListColumns.captionWidth(property, scaler) + captionFunnelRoom * 2,
          ),
          reason: '$property at ${scale}x',
        );
      }
    }
  });

  test("a sorted caption's arrow and its funnel fit in the room right of "
      'it, before the next column', () {
    for (final scale in scales) {
      final scaler = TextScaler.linear(scale);
      for (final property in TitleProperty.values) {
        if (property == TitleProperty.status) continue;
        final right =
            ListColumns.widthOf(property, scaler) -
            ListColumns.centreOf(property, scaler) -
            ListColumns.captionWidth(property, scaler) / 2;
        expect(
          right + ListColumns.gap,
          greaterThanOrEqualTo(
            Tokens.space1 + Tokens.text1 + captionFunnelRoom,
          ),
          reason: '$property at ${scale}x',
        );
      }
    }
  });

  test('at every text size the open status chip fits its column, and the '
      'Status caption, centred on the chip at rest, stays clear of the next '
      'column', () {
    for (final scale in scales) {
      final scaler = TextScaler.linear(scale);
      const status = TitleProperty.status;
      final width = ListColumns.widthOf(status, scaler);
      expect(width, greaterThanOrEqualTo(StatusChip.widest(scaler)));
      expect(
        ListColumns.captionWidth(status, scaler) / 2,
        lessThanOrEqualTo(
          width - ListColumns.centreOf(status, scaler) + ListColumns.gap,
        ),
        reason: '${scale}x',
      );
    }
  });

  test('the Type column holds its longest word at every text size', () {
    for (final scale in scales) {
      final scaler = TextScaler.linear(scale);
      expect(
        ListColumns.widthOf(TitleProperty.type, scaler),
        greaterThanOrEqualTo(
          measureText(
            'TV Special',
            AppText.label(Tokens.ink),
            textScaler: scaler,
          ).width,
        ),
        reason: '${scale}x',
      );
    }
  });

  test('the cover follows the row height: 12 shorter, two thirds as wide', () {
    for (final (height, row, cover) in [
      (RowHeight.short, Tokens.listRowShort, 29.0),
      (RowHeight.medium, Tokens.listRowHeight, Tokens.listCoverWidth),
      (RowHeight.tall, Tokens.listRowTall, 56.0),
    ]) {
      final columns = ListColumns(ListDisplay(rowHeight: height));
      expect(columns.rowHeight, row);
      expect(columns.coverWidth, cover);
    }
  });

  // last: the fonts it loads stay loaded for the rest of the file
  testWidgets('the kept widths are measured again once the fonts change', (
    tester,
  ) async {
    const scaler = TextScaler.linear(1);
    final before = ListColumns.widthOf(TitleProperty.yourScore, scaler);
    await loadAppFonts();
    await tester.pump();
    expect(ListColumns.widthOf(TitleProperty.yourScore, scaler), isNot(before));
  });
}
