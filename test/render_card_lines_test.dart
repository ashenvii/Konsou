import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_display.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/library_rows.dart';
import 'support/library_screen_app.dart';
import 'support/render_png.dart';

/// Renders the cards and the wide cards with fewer and fewer things shown,
/// and at the counts Across can be set to. Does nothing in `check`. Set
/// KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final rows = [
    buildRow(
      'a',
      name: 'Sousou no Frieren',
      addedAt: 99,
      episodesWatched: 9,
      episodes: 28,
      score: 9,
      malScore: 9.29,
      malId: 1,
      hasDetails: true,
      mediaType: 'tv',
      startDate: '2023-09-29',
    ),
    buildRow(
      'b',
      name: 'Kaguya-sama wa Kokurasetai: Tensai-tachi no Renai Zunousen',
      addedAt: 98,
      status: EntryStatus.completed,
      episodesWatched: 13,
      episodes: 13,
      score: 10,
      malScore: 8.98,
      malId: 2,
      hasDetails: true,
      mediaType: 'tv',
      startDate: '2022-04-09',
      seasonNumber: 3,
      seasonsDone: 3,
      seasonsTotal: 3,
    ),
    buildRow(
      'c',
      name: 'One Piece',
      addedAt: 97,
      status: EntryStatus.rewatching,
      episodesWatched: 1071,
      episodes: 1100,
      score: 8,
      malScore: 8.73,
      malId: 3,
      hasDetails: true,
      mediaType: 'tv',
      startDate: '1999-10-20',
    ),
    buildRow(
      'd',
      name: 'Shingeki no Kyojin',
      addedAt: 96,
      episodesWatched: 5,
      episodes: 16,
      malId: 4,
      hasDetails: true,
      mediaType: 'tv',
      startDate: '2013-04-07',
      seasonNumber: 12,
      seasonsDone: 11,
      seasonsTotal: 12,
    ),
    buildRow(
      'e',
      name: 'Look Back',
      addedAt: 95,
      status: EntryStatus.planned,
      episodes: 1,
      malScore: 8.58,
      malId: 5,
      hasDetails: true,
      mediaType: 'movie',
      startDate: '2024-06-28',
    ),
    buildRow(
      'f',
      name: 'Saved name only',
      addedAt: 90,
      status: EntryStatus.dropped,
    ),
    ...manyRows(12),
  ];

  const shown = {
    'default': null,
    'all': TitleProperty.values,
    'nostatus': [
      TitleProperty.episodes,
      TitleProperty.yourScore,
      TitleProperty.year,
    ],
    'facts': [TitleProperty.type, TitleProperty.year, TitleProperty.malScore],
    'status': [TitleProperty.status],
    'score': [TitleProperty.yourScore],
    'bare': <TitleProperty>[],
  };

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required String layout,
    required Size size,
    List<TitleProperty>? properties,
    int? count,
    double textScale = 1,
  }) async {
    // a new container, which reads what is saved
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.setMockInitialValues({
      'library.layout': layout,
      if (properties != null)
        'library.$layout.shown': [
          for (final property in properties) property.name,
        ],
      if (count != null) ...{
        'library.$layout.auto': false,
        'library.$layout.perRow': count,
      },
    });
    final key = await pumpLibraryShot(
      tester,
      rows: Future.value(rows),
      size: size,
      textScale: textScale,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await capturePng(tester, key, '$folder/lines_${layout}_$name.png');
  }

  for (final layout in ['grid', 'wide']) {
    testWidgets('render the $layout cards with less and less shown', (
      tester,
    ) async {
      for (final MapEntry(key: name, value: properties) in shown.entries) {
        await shoot(
          tester,
          name,
          layout: layout,
          size: const Size(1100, 700),
          properties: properties,
        );
      }
      await shoot(
        tester,
        'phone',
        layout: layout,
        size: const Size(380, 760),
        properties: TitleProperty.values,
      );
      await shoot(
        tester,
        'phone_large',
        layout: layout,
        size: const Size(360, 760),
        textScale: 1.5,
      );
      for (final count in [2, 4, 6]) {
        await shoot(
          tester,
          'count$count',
          layout: layout,
          size: const Size(1600, 860),
          count: count,
        );
      }
    }, skip: folder == null);
  }
}
