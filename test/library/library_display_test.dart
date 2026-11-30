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
    expect(display.showsFacts, isFalse);
    expect(display.cardWidth, isNull);
  });

  test('the footer goes once both status and episodes are off', () {
    expect(
      const GridDisplay(shown: {TitleProperty.episodes}).showsFoot,
      isTrue,
    );
    expect(const GridDisplay(shown: {TitleProperty.year}).showsFoot, isFalse);
    expect(const GridDisplay(shown: {TitleProperty.year}).showsFacts, isTrue);
  });

  test('both layouts offer every property, each once', () {
    expect(listProperties.toSet(), TitleProperty.values.toSet());
    expect(cardProperties.toSet(), TitleProperty.values.toSet());
    expect(listProperties, hasLength(TitleProperty.values.length));
    expect(cardProperties, hasLength(TitleProperty.values.length));
  });
}
