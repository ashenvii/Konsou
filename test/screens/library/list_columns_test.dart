import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/screens/library/list_columns.dart';

void main() {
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

  test('a column turned off gives its width back to the name', () {
    const all = ListColumns(ListDisplay(shown: {...TitleProperty.values}));
    const fewer = ListColumns(ListDisplay(shown: {TitleProperty.episodes}));
    const scaler = TextScaler.linear(1);
    expect(
      all.besideName(scaler) - fewer.besideName(scaler),
      ListColumns.status +
          ListColumns.mal +
          ListColumns.yourScore(scaler) +
          ListColumns.type +
          ListColumns.year,
    );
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
}
