import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/screens/library/display_panel.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/library_rows.dart';
import 'support/library_screen_app.dart';
import 'support/render_png.dart';

/// Renders the Library in the states the owner asked to see: loading, the
/// status menu, a row's menu, and the letter strip. Does
/// nothing in `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  Future<GlobalKey> pump(
    WidgetTester tester, {
    required List<LibraryRow>? rows,
    required String layout,
  }) {
    SharedPreferences.setMockInitialValues({'library.layout': layout});
    return pumpLibraryShot(
      tester,
      rows: rows == null
          ? Completer<List<LibraryRow>>().future
          : Future.value(rows),
    );
  }

  for (final layout in ['grid', 'wide', 'list']) {
    testWidgets('render the loading $layout', (tester) async {
      final key = await pump(tester, rows: null, layout: layout);
      await tester.pump(const Duration(milliseconds: 500));
      await capturePng(tester, key, '$folder/loading_$layout.png');
    }, skip: folder == null);
  }

  for (final layout in ['grid', 'wide', 'list']) {
    for (final size in const [
      Size(1100, 700),
      Size(1600, 860),
      Size(380, 700),
    ]) {
      testWidgets('render a $layout title Undo changed, ${size.width}', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({'library.layout': layout});
        final key = await pumpLibraryShot(
          tester,
          rows: Future.value(sampleRows),
          size: size,
        );
        await tester.pump(const Duration(milliseconds: 500));
        libraryContainer(tester)
            .read(libraryLitProvider.notifier)
            .light([sampleRows[1].entryId]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await capturePng(
          tester,
          key,
          '$folder/lit_${layout}_${size.width.round()}.png',
        );
        await tester.pump(Timings.rowLitHold);
      }, skip: folder == null);
    }
  }

  for (final layout in ['grid', 'wide', 'list']) {
    for (final width in [960.0, 1920.0]) {
      testWidgets('render $layout by name with a filter on, $width', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          'library.layout': layout,
          'library.sort': 'name',
        });
        final key = await pumpLibraryShot(
          tester,
          rows: Future.value(sampleRows),
          size: Size(width, 860),
        );
        libraryContainer(tester)
            .read(libraryFilterChoiceProvider.notifier)
            .toggle(FilterField.type, 'TV');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        await capturePng(
          tester,
          key,
          '$folder/filtered_${layout}_${width.round()}.png',
        );
      }, skip: folder == null);
    }
  }

  testWidgets('render short rows at twice the text size', (tester) async {
    SharedPreferences.setMockInitialValues({
      'library.layout': 'list',
      'library.list.rowHeight': 'short',
    });
    final key = await pumpLibraryShot(
      tester,
      rows: Future.value(sampleRows),
      textScale: 2,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await capturePng(tester, key, '$folder/short_large.png');
  }, skip: folder == null);

  testWidgets('render the status menu and a row menu', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'list');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('All').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capturePng(tester, key, '$folder/status_menu.png');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.tap(
      find.text('Kaguya-sama: Love Is War'),
      buttons: kSecondaryButton,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capturePng(tester, key, '$folder/row_menu.png');
  }, skip: folder == null);

  for (final layout in ['grid', 'wide', 'list']) {
    testWidgets('render the $layout Display panel', (tester) async {
      final key = await pump(tester, rows: sampleRows, layout: layout);
      await tester.tap(find.bySemanticsLabel(RegExp('^Display, ')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await capturePng(tester, key, '$folder/display_$layout.png');
    }, skip: folder == null);
  }

  testWidgets('render the Sort key and its menu', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'grid');
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort, ')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capturePng(tester, key, '$folder/sort_menu.png');
  }, skip: folder == null);

  testWidgets('render the grid Display with every property', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'grid');
    await tester.tap(find.bySemanticsLabel(RegExp('^Display, ')));
    await tester.pump();
    for (final chip in ['Type', 'Year', 'MAL']) {
      await tester.tap(
        find
            .descendant(
              of: find.byType(DisplayPanel),
              matching: find.text(chip),
            )
            .last,
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 600));
    await capturePng(tester, key, '$folder/display_grid_all.png');
  }, skip: folder == null);

  testWidgets('render the Filter panel and its fields', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'grid');
    await tester.tap(find.byType(LibraryFilterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await capturePng(tester, key, '$folder/filter_panel.png');
    await tester.tap(find.bySemanticsLabel(RegExp('^TV, ')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Save preset...'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await capturePng(tester, key, '$folder/filter_type.png');
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.ensureVisible(find.text('Unrated only'));
    await tester.pump(const Duration(milliseconds: 600));
    await capturePng(tester, key, '$folder/filter_score.png');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await capturePng(tester, key, '$folder/filter_line.png');
  }, skip: folder == null);

  for (final (size, scale) in const [
    (Size(1600, 860), 1.0),
    (Size(380, 760), 1.0),
    (Size(360, 760), 1.5),
  ]) {
    testWidgets('render the filters of a full library, ${size.width}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'library.layout': 'grid'});
      final key = await pumpLibraryShot(
        tester,
        rows: Future.value(manyRows(400)),
        size: size,
        textScale: scale,
      );
      await tester.tap(find.byType(LibraryFilterKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final width = size.width.round();
      await capturePng(tester, key, '$folder/filter_full_$width.png');
      final genre = find.bySemanticsLabel(RegExp('^Genre, '));
      await tester.ensureVisible(genre);
      await tester.pump(const Duration(milliseconds: 600));
      await capturePng(tester, key, '$folder/filter_middle_$width.png');
      await tester.tap(genre);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      for (final value in ['Adventure', 'Combat Sports', 'Drama']) {
        await tester.tap(find.bySemanticsLabel(RegExp('^$value, ')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 600));
      await capturePng(tester, key, '$folder/filter_genre_$width.png');
      await tester.tap(find.bySemanticsLabel('Back to all filters'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await capturePng(tester, key, '$folder/filter_set_$width.png');
    }, skip: folder == null);
  }

  testWidgets('render the shortcut tip under the Filter key', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'grid');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(LibraryFilterKey)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    await capturePng(tester, key, '$folder/tip_filter.png');
  }, skip: folder == null);

  testWidgets('render the letter strip', (tester) async {
    final key = await pump(tester, rows: sampleRows, layout: 'grid');
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort, ')));
    await tester.pump();
    await tester.tap(find.text('Name').last);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    final probe = await tester.startGesture(
      tester.getCenter(find.text('K').last),
    );
    await tester.pump();
    await tester.pump();
    await capturePng(tester, key, '$folder/letter_strip.png');
    await probe.up();
    await tester.pump();
  }, skip: folder == null);
}
