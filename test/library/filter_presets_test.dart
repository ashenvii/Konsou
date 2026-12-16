import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/filter_presets.dart';
import 'package:konsou/library/library_filter.dart';

void main() {
  final behind = const LibraryFilter()
      .toggle(FilterField.airing, 'Airing')
      .toggle(FilterField.other, behindOnEpisodes);
  final best = const LibraryFilter()
      .withRange(FilterField.year, const FilterRange(from: 2020))
      .withRange(FilterField.yourScore, const FilterRange(from: 8))
      .withRange(FilterField.malScore, const FilterRange(from: 8.5, to: 9.1));
  final presets = [
    FilterPreset(id: 'a', name: 'Behind on airing', filter: behind),
    FilterPreset(id: 'b', name: 'Best', filter: best),
  ];

  test('a preset is lit only while its filters are exactly the ones on', () {
    expect(findLitPreset(presets, behind)?.id, 'a');
    expect(findLitPreset(presets, best)?.id, 'b');
    expect(findLitPreset(presets, behind.toggle(FilterField.type, 'TV')), null);
    expect(findLitPreset(presets, const LibraryFilter()), null);
  });

  test('a new preset is named for its filters, in the panel\'s order', () {
    expect(suggestPresetName(behind), 'Airing, $behindOnEpisodes');
    expect(suggestPresetName(best), '2020 or more, 8 or more, 8.5 to 9.1');
  });

  test('a long name keeps only the values that fit whole', () {
    var many = const LibraryFilter();
    for (final genre in ['Action', 'Adventure', 'Comedy', 'Drama', 'Mystery']) {
      many = many.toggle(FilterField.genre, genre);
    }
    // all five would be 41 characters
    expect(suggestPresetName(many), 'Action, Adventure, Comedy, Drama');
  });

  test('one value longer than a name may be is cut at the most', () {
    final studio = 'S' * (presetNameMax + 5);
    final one = const LibraryFilter().toggle(FilterField.studio, studio);
    expect(suggestPresetName(one), 'S' * presetNameMax);
  });

  test('presets come back as they were saved', () {
    final back = decodePresets(encodePresets(presets));
    expect([for (final p in back) p.id], ['a', 'b']);
    expect([for (final p in back) p.name], ['Behind on airing', 'Best']);
    expect(back[0].filter, behind);
    expect(back[1].filter, best);
  });

  test('Unrated comes back, and a field this version does not know is '
      'left out', () {
    final unrated = const LibraryFilter().withRange(
      FilterField.yourScore,
      const FilterRange(unrated: true),
    );
    final saved = encodePresets([
      FilterPreset(id: 'u', name: 'Unrated', filter: unrated),
    ]).replaceFirst('"picked":{}', '"picked":{"mood":["calm"]}');
    final back = decodePresets(saved);
    expect(back.single.filter, unrated);
  });

  test('anything unreadable gives no presets', () {
    expect(decodePresets('not json'), isEmpty);
    expect(decodePresets('{"id":1}'), isEmpty);
  });
}
