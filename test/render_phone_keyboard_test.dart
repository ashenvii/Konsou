import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/score_key.dart';
import 'package:konsou/components/notes_field.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/gallery/library_rows_section.dart';
import 'package:konsou/screens/detail/entry_more_key.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_heading.dart';

import 'support/detail_app.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';

/// Renders what is typed in on a phone with its keyboard up, upright and on
/// its side, a word of it held with the tools over it, the Library's status
/// menu, the ten stars, and a note kept from the last time. The keyboard is a
/// bare strip at the foot. Does nothing in `check`. Set KONSOU_SHOTS to an
/// output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  const bars = EdgeInsets.only(top: 24, bottom: 16);
  const phones = {
    'up': (Size(360, 780), 280.0),
    'side': (Size(780, 360), 190.0),
    'side568': (Size(568, 320), 170.0),
  };

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<PhoneApp> pumpList(
    WidgetTester tester,
    Size size, {
    Map<String, String> saved = const {},
  }) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      rows: sampleRows,
      saved: saved,
    );
    await settle(tester);
    return app;
  }

  Future<PhoneApp> openTitle(WidgetTester tester, Size size) async {
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      titlePages: buildDetailOverrides(
        page: DetailPageData(details: frierenDetails(), entry: frierenEntry),
        order: sampleWatchOrder,
      ),
    );
    unawaited(app.router.push(buildTitlePath(frierenId)));
    await settle(tester);
    return app;
  }

  for (final MapEntry(key: way, value: (size, keyboard)) in phones.entries) {
    Future<void> type(WidgetTester tester, Finder field, String text) async {
      await tester.ensureVisible(field);
      await settle(tester);
      await tester.tap(field);
      await tester.pump();
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await settle(tester);
      await tester.enterText(find.byType(EditableText).last, text);
      await settle(tester);
    }

    testWidgets('render the episode typed in the quick panel $way', (
      tester,
    ) async {
      final app = await pumpList(
        tester,
        size,
        saved: {'library.layout': 'grid'},
      );
      await tester.longPress(find.byType(LibraryGridCard).first);
      await settle(tester);
      await type(tester, find.byType(TypedCount), '12');
      await capturePng(tester, app.shot, '$folder/keyboard_count_$way.png');
    }, skip: folder == null);

    testWidgets('render the status menu $way', (tester) async {
      final app = await pumpList(tester, size);
      await tester.tap(
        find.descendant(
          of: find.byType(LibraryHeading),
          matching: find.text('All'),
        ),
      );
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/keyboard_status_$way.png');
    }, skip: folder == null);

    testWidgets('render the note typed in the entry sheet $way', (
      tester,
    ) async {
      final app = await openTitle(tester, size);
      await tester.tap(find.byType(EntryMoreKey).hitTestable().last);
      await settle(tester);
      await tester.tap(find.text('Edit entry'));
      await settle(tester);
      await type(
        tester,
        find.byType(NotesField),
        'Seen with the family over the winter.\nThe second part starts slower '
        'and is worth it.\nAsk about the manga.',
      );
      await capturePng(tester, app.shot, '$folder/keyboard_note_$way.png');
      final note = tester.getTopLeft(find.byType(EditableText).last);
      await tester.longPressAt(note + const Offset(120, 34));
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/keyboard_held_$way.png');
    }, skip: folder == null);

    testWidgets('render the ten stars $way', (tester) async {
      final app = await openTitle(tester, size);
      await tester.tap(find.byType(ScoreKey).hitTestable());
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/stars_$way.png');
    }, skip: folder == null);

    // a title with no MyAnimeList page, its note half written the last time
    testWidgets('render the menu and the kept note $way', (tester) async {
      final app = await pumpPhoneApp(
        tester,
        size: size,
        bars: bars,
        saved: {'noteDraft.n': 'Seen with the family over the winter, the'},
        titlePages: buildDetailOverrides(),
      );
      unawaited(app.router.push(buildEntryPath('n')));
      await settle(tester);
      await tester.tap(find.byType(EntryMoreKey).hitTestable().last);
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/unlinked_menu_$way.png');
      await tester.tap(find.text('Edit entry'));
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/unlinked_note_$way.png');
    }, skip: folder == null);
  }
}
