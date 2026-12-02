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

  test('the list starts with today\'s columns, type and year off', () {
    const display = ListDisplay();
    expect(display.shown, {
      TitleProperty.status,
      TitleProperty.episodes,
      TitleProperty.malScore,
      TitleProperty.yourScore,
    });
    expect(display.rowHeight, RowHeight.medium);
  });

  test('a card starts with the status and the count, as today', () {
    const display = GridDisplay();
    expect(display.showsFoot, isTrue);
    expect(display.perRow, isNull);
  });

  test('the row under the cover holds the year, MAL score and the count; '
      'status and your score sit on the cover', () {
    for (final property in [
      TitleProperty.episodes,
      TitleProperty.year,
      TitleProperty.malScore,
    ]) {
      expect(GridDisplay(shown: {property}).showsFoot, isTrue);
    }
    expect(
      const GridDisplay(
        shown: {
          TitleProperty.status,
          TitleProperty.yourScore,
          TitleProperty.type,
        },
      ).showsFoot,
      isFalse,
    );
  });

  test('both layouts offer every property, each once', () {
    expect(listProperties.toSet(), TitleProperty.values.toSet());
    expect(cardProperties.toSet(), TitleProperty.values.toSet());
    expect(listProperties, hasLength(TitleProperty.values.length));
    expect(cardProperties, hasLength(TitleProperty.values.length));
  });

  test('a new layout is at its defaults; a change or Auto off is not', () {
    expect(const ListDisplay().isDefault, isTrue);
    expect(const ListDisplay(rowHeight: RowHeight.tall).isDefault, isFalse);
    expect(const GridDisplay().isDefault, isTrue);
    expect(const GridDisplay(count: 5).isDefault, isTrue);
    expect(const GridDisplay(count: 5, auto: false).isDefault, isFalse);
    expect(const GridDisplay(shown: {TitleProperty.status}).isDefault, isFalse);
  });
}
