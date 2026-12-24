import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/library_display.dart';

void main() {
  test('a property toggles on and off without touching the rest', () {
    const start = {TitleProperty.status, TitleProperty.episodes};
    final off = toggleProperty(start, TitleProperty.status);
    expect(off, {TitleProperty.episodes});
    expect(toggleProperty(off, TitleProperty.status), start);
    expect(start, hasLength(2));
  });

  test('the list starts with its three numbers, the status and the type', () {
    const display = ListDisplay();
    expect(display.shown, {
      TitleProperty.status,
      TitleProperty.episodes,
      TitleProperty.malScore,
      TitleProperty.yourScore,
      TitleProperty.type,
    });
    expect(display.rowHeight, RowHeight.medium);
  });

  test('a card starts with the status, the count and your score; a wide one '
      'with everything', () {
    const cards = GridDisplay();
    expect(cards.shown, {
      TitleProperty.status,
      TitleProperty.episodes,
      TitleProperty.yourScore,
    });
    expect(cards.showsFacts, isFalse);
    expect(cards.perRow, isNull);
    final wide = GridDisplay.start(wide: true);
    expect(wide.shown, TitleProperty.values.toSet());
    expect(wide.isDefault, isTrue);
    expect(wide.copyWith(shown: cards.shown).isDefault, isFalse);
  });

  test('the small line holds the type, the year and MAL score', () {
    for (final property in TitleProperty.values) {
      expect(
        GridDisplay(shown: {property}).showsFacts,
        {
          TitleProperty.type,
          TitleProperty.year,
          TitleProperty.malScore,
        }.contains(property),
        reason: property.name,
      );
    }
  });

  test(
    'Display offers every property once; the list\'s columns are the numbers',
    () {
      expect(listProperties, [
        TitleProperty.episodes,
        TitleProperty.malScore,
        TitleProperty.yourScore,
      ]);
      expect(displayProperties.toSet(), TitleProperty.values.toSet());
      expect(displayProperties, hasLength(TitleProperty.values.length));
    },
  );

  test('a new layout is at its defaults; a change or Auto off is not', () {
    expect(const ListDisplay().isDefault, isTrue);
    expect(const ListDisplay(rowHeight: RowHeight.tall).isDefault, isFalse);
    expect(const GridDisplay().isDefault, isTrue);
    expect(const GridDisplay(count: 5).isDefault, isTrue);
    expect(const GridDisplay(count: 5, auto: false).isDefault, isFalse);
    expect(const GridDisplay(shown: {TitleProperty.status}).isDefault, isFalse);
  });
}
