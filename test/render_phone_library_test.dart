import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_display_key.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_sort_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/library_screen_app.dart';
import 'support/render_png.dart';

/// Renders the Library as a phone shows it, upright and on its side, with its
/// panels. Does nothing in `check`. Set KONSOU_SHOTS to an output folder and
/// run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  const settle = Duration(milliseconds: 700);

  Future<GlobalKey> pump(
    WidgetTester tester,
    Size size,
    Map<String, Object> saved,
  ) async {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
    SharedPreferences.setMockInitialValues(saved);
    final key = await pumpLibraryShot(
      tester,
      rows: Future.value(sampleRows),
      size: size,
    );
    await tester.pump(settle);
    return key;
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.pump();
    await tester.pump(settle);
    await tester.pump(settle);
    await capturePng(tester, key, '$folder/phone_$name.png');
  }

  // a small phone, then a common one less its bars
  const sizes = {
    'up': Size(360, 740),
    'side': Size(740, 330),
    'up412': Size(412, 843),
    'side868': Size(868, 364),
  };

  for (final MapEntry(key: way, value: size) in sizes.entries) {
    for (final layout in ['grid', 'wide', 'list']) {
      testWidgets('render $layout $way', (tester) async {
        final key = await pump(tester, size, {'library.layout': layout});
        await shoot(tester, key, '${layout}_$way');
      }, skip: folder == null);
    }

    testWidgets('render the list by name $way', (tester) async {
      final key = await pump(tester, size, {'library.layout': 'list'});
      libraryContainer(tester)
          .read(librarySortChoiceProvider.notifier)
          .pickSort(SortBy.name);
      await shoot(tester, key, 'name_$way');
    }, skip: folder == null);

    testWidgets('render the filters that are on $way', (tester) async {
      final key = await pump(tester, size, {'library.layout': 'list'});
      libraryContainer(tester).read(libraryFilterChoiceProvider.notifier)
        ..toggle(FilterField.type, 'TV')
        ..setRange(FilterField.year, const FilterRange(from: 2000, to: 2026))
        ..setRange(FilterField.yourScore, const FilterRange(from: 1));
      await shoot(tester, key, 'on_$way');
    }, skip: folder == null);

    for (final (name, type) in [
      ('sort', LibrarySortKey),
      ('display', LibraryDisplayKey),
      ('filter', LibraryFilterKey),
    ]) {
      testWidgets('render $name $way', (tester) async {
        final key = await pump(tester, size, {'library.layout': 'grid'});
        await tester.tap(find.byType(type));
        await shoot(tester, key, '${name}_$way');
      }, skip: folder == null);
    }

    for (final (layout, type) in [
      ('grid', LibraryGridCard),
      ('list', LibraryListRow),
    ]) {
      testWidgets('render the quick panel, $layout $way', (tester) async {
        final key = await pump(tester, size, {'library.layout': layout});
        await tester.longPress(find.byType(type).first);
        await shoot(tester, key, 'quick_${layout}_$way');
      }, skip: folder == null);
    }
  }

  for (final across in [3, 4]) {
    testWidgets('render $across across', (tester) async {
      final key = await pump(tester, sizes['up']!, {
        'library.layout': 'grid',
        'library.grid.perRow': across,
        'library.grid.auto': false,
      });
      await shoot(tester, key, 'across$across');
    }, skip: folder == null);
  }
}
