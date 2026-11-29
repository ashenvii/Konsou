import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/screens/library/list_columns.dart';

void main() {
  const scales = [1.0, 1.25, 1.5, 2.0];

  test('a wide row always leaves the name a card width', () {
    for (final scale in scales) {
      final textScaler = TextScaler.linear(scale);
      for (var width = 300.0; width <= 2000; width++) {
        if (const ListColumns().isNarrow(width, textScaler)) continue;
        expect(
          width - const ListColumns().besideName(textScaler),
          greaterThanOrEqualTo(Tokens.gridCardMinWidth),
          reason: '$width wide at ${scale}x',
        );
      }
    }
  });

  test('the row goes narrow the moment the name would drop below a card', () {
    for (final scale in scales) {
      final textScaler = TextScaler.linear(scale);
      final edge =
          const ListColumns().besideName(textScaler) + Tokens.gridCardMinWidth;
      expect(const ListColumns().isNarrow(edge, textScaler), isFalse);
      expect(const ListColumns().isNarrow(edge - 1, textScaler), isTrue);
    }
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

  test('a narrow row keeps only Episodes as a column', () {
    const columns = ListColumns(ListDisplay(shown: {...TitleProperty.values}));
    for (final property in TitleProperty.values) {
      expect(
        columns.hasColumn(property, narrow: true),
        property == TitleProperty.episodes,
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
}
