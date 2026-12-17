import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/screens/library/library_filter_key.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/library/filter_presets.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/render_png.dart';

/// Renders the presets in the Filter panel at their limits: the longest
/// name, many presets, a narrow window, large text, and each step of saving,
/// renaming and deleting. Does nothing in `check`. Set KONSOU_SHOTS to an
/// output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  // 40 characters, the most a name may be
  final longest = 'Airing TV comedies from 2020 rated 8 up!';
  assert(longest.length == presetNameMax);

  FilterPreset preset(String id, String name, String type) => FilterPreset(
    id: id,
    name: name,
    filter: const LibraryFilter().toggle(FilterField.type, type),
  );

  final few = [
    preset('a', 'Films', 'Movie'),
    preset('b', longest, 'TV'),
    preset('c', 'Shorts', 'ONA'),
  ];
  final many = [
    for (var i = 0; i < 12; i++)
      preset('m$i', i.isEven ? 'Preset number ${i + 1}' : longest, 'TV'),
  ];

  Future<GlobalKey> pump(
    WidgetTester tester, {
    required List<FilterPreset> presets,
    Size size = const Size(1100, 700),
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues({
      'library.layout': 'grid',
      'library.presets': encodePresets(presets),
    });
    await loadAppFonts();
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRowsProvider.overrideWith((ref) => Future.value(sampleRows)),
          coverStoreProvider.overrideWithValue(null),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
        ],
        child: RepaintBoundary(
          key: key,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(textScale),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(fontFamily: Tokens.sans),
                child: ColoredBox(
                  color: Tokens.ground,
                  child: Overlay(
                    initialEntries: [
                      OverlayEntry(
                        builder: (_) => LibraryScreen(onOpen: (_) {}),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byType(LibraryFilterKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return key;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('render a few presets, the longest name among them', (
    tester,
  ) async {
    final key = await pump(tester, presets: few);
    await capturePng(tester, key, '$folder/presets_few.png');
    await tester.tap(find.text('Films'));
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_one_on.png');
  }, skip: folder == null);

  testWidgets('render twelve presets', (tester) async {
    final key = await pump(tester, presets: many);
    await capturePng(tester, key, '$folder/presets_many.png');
  }, skip: folder == null);

  testWidgets('render a narrow window at 150% text', (tester) async {
    final key = await pump(
      tester,
      presets: few,
      size: const Size(480, 800),
      textScale: 1.5,
    );
    await capturePng(tester, key, '$folder/presets_narrow_150.png');
  }, skip: folder == null);

  testWidgets('render a phone-width window at 150% text', (tester) async {
    final key = await pump(
      tester,
      presets: few,
      size: const Size(360, 800),
      textScale: 1.5,
    );
    await capturePng(tester, key, '$folder/presets_phone_150.png');
  }, skip: folder == null);

  testWidgets('render saving: the name offered, the longest typed, saved', (
    tester,
  ) async {
    final key = await pump(tester, presets: few);
    // two types, which no saved preset has
    await tester.tap(find.bySemanticsLabel(RegExp('^Type, ')));
    await settle(tester);
    await tester.tap(find.text('TV').last);
    await tester.pump();
    await tester.tap(find.text('Movie').last);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(RegExp('^Type, ')));
    await settle(tester);
    await tester.tap(find.text('Save preset'));
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_save_offered.png');
    // one more than the most, to show where it stops
    await tester.enterText(find.byType(EditableText).last, '${longest}X');
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_save_longest.png');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_saved.png');
  }, skip: folder == null);

  testWidgets('render rename, delete and the right click menu', (tester) async {
    final key = await pump(tester, presets: few);
    await tester.tap(find.bySemanticsLabel('Rename $longest'));
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_rename.png');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Delete $longest'));
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_delete.png');
    await tester.tap(find.text('Keep it'));
    await settle(tester);
    await tester.tapAt(
      tester.getCenter(find.text('Films')),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await settle(tester);
    await capturePng(tester, key, '$folder/presets_context_menu.png');
  }, skip: folder == null);
}
