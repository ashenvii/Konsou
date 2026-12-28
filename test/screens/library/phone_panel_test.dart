import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/lit_cover.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/episode_control.dart';
import 'package:konsou/components/flat_key.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/components/word_icon.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/card_details.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/phone_panel_top.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import '../../support/library_rows.dart';
import '../../support/library_screen_app.dart';
import '../../support/phone_app.dart';
import '../../support/pump_widget.dart';
import '../../support/render_png.dart';

class _Edits extends FakeEdits {
  @override
  Future<void> rate(
    String entryId,
    int? score, {
    bool quietFailure = false,
  }) async => calls.add('rate $entryId $score');
}

class _Hidden extends HiddenTitles {
  @override
  Future<Set<int>> build() async => {1};
}

void main() {
  const upright = Size(360, 780);
  const onSide = Size(780, 360);
  const bars = EdgeInsets.only(top: 24, bottom: 16);
  final words = [for (final status in EntryStatus.values) status.label];
  late _Edits edits;

  Finder key(String label) => find.descendant(
    of: find.byType(QuickPanel),
    matching: find.byWidgetPredicate((w) => w is Pressable && w.label == label),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  LibraryRow row({
    String name = 'Sousou no Frieren',
    EntryStatus status = EntryStatus.watching,
    int watched = 5,
    int episodes = 24,
    int? score,
  }) => buildRow(
    'a',
    name: name,
    malId: 1,
    status: status,
    episodesWatched: watched,
    episodes: episodes,
    score: score,
    mediaType: 'tv',
    airingStatus: 'finished_airing',
  );

  Future<PhoneApp> open(
    WidgetTester tester, {
    LibraryRow? of,
    Size size = upright,
    double textScale = 1,
    File? cover,
    PictureLook? look,
    bool hidden = false,
  }) async {
    edits = _Edits();
    final app = await pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      textScale: textScale,
      rows: [of ?? row()],
      saved: {'library.layout': 'list'},
      titlePages: [entryActionsProvider.overrideWithValue(edits)],
      more: [
        if (hidden) hiddenTitlesProvider.overrideWith(_Hidden.new),
        if (cover != null) ...[
          keptCoversProvider.overrideWithBuild(
            (ref, notifier) async => {
              for (final size in CoverSize.values) (1, size): cover,
            },
          ),
          pictureLookProvider(cover.path).overrideWith((ref) async => look),
        ],
      ],
    );
    await tester.longPress(find.byType(LibraryListRow).first);
    await settle(tester);
    return app;
  }

  testWidgets('every status is a key of its own, three to a line', (
    tester,
  ) async {
    await open(tester, of: row(status: EntryStatus.completed));
    expect({
      for (final word in words) tester.getRect(key(word)).top,
    }, hasLength(2));
    await tester.tap(key('Rewatching'));
    await tester.pump();
    expect(edits.calls, ['status a rewatching']);
    expect(find.byType(QuickPanel), findsOneWidget);
  });

  testWidgets('large text folds the statuses, and no word shrinks or is cut', (
    tester,
  ) async {
    for (final (size, scale, lines) in [
      (upright, 1.0, 2),
      (const Size(320, 568), 1.0, 2),
      (upright, 1.3, 3),
      (upright, 2.0, 6),
      (onSide, 1.0, 2),
      (onSide, 2.0, 6),
    ]) {
      await open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(
        {for (final word in words) tester.getRect(key(word)).top},
        hasLength(lines),
        reason: '$size at $scale',
      );
      for (final word in words) {
        final face = tester.getRect(
          find.descendant(of: key(word), matching: find.byType(FlatKey)),
        );
        final text = find.descendant(of: key(word), matching: find.text(word));
        final line = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        expect(line.didExceedMaxLines, isFalse, reason: word);
        expect(line.size.width, lessThanOrEqualTo(face.width), reason: word);
        expect(
          line.textScaler.scale(line.text.style!.fontSize!),
          Tokens.touchChipText * scale,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('beside its icon a status word stands level with it', (
    tester,
  ) async {
    for (final scale in [1.3, 2.0]) {
      await open(tester, textScale: scale);
      for (final word in words) {
        final icon = tester.getRect(
          find.descendant(of: key(word), matching: find.byType(WordIcon)),
        );
        final text = find.descendant(
          of: find.descendant(of: key(word), matching: find.text(word)),
          matching: find.byType(RichText),
        );
        // its capitals sit this much over the middle of their line
        final drop = AppText.capDrop(
          tester.widget<RichText>(text).text.style!,
          textScaler: TextScaler.linear(scale),
        );
        expect(
          tester.getRect(text).center.dy - drop,
          closeTo(icon.center.dy, 0.5),
          reason: '$word at $scale',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a title Streamer mode hides has no picture behind its name', (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(LitCover), findsOneWidget);
    final tall = tester.getSize(find.byType(PhonePanelTop)).height;
    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, hidden: true);
    expect(find.byType(LitCover), findsNothing);
    expect(tester.getSize(find.byType(PhonePanelTop)).height, lessThan(tall));
  });

  testWidgets('the plus names the episode it adds while there is room', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Episode 6'), findsOneWidget);
    await tester.tap(find.text('Episode 6'));
    await tester.pump();
    expect(edits.calls, ['episode a']);
    // the control is as wide as the keys under it
    expect(
      tester.getSize(find.byType(EpisodeControl)).width,
      upright.width - 2 * Tokens.space4,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, of: row(watched: 1050, episodes: 1122), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(find.text('Episode 1051'), findsNothing);
    expect(key('One episode more'), findsOneWidget);
  });

  testWidgets('with all of it watched there is no episode to add', (
    tester,
  ) async {
    await open(tester, of: row(status: EntryStatus.completed, watched: 24));
    await tester.tap(key('One episode more'));
    await tester.pump();
    expect(edits.calls, isEmpty);
    expect(find.text('All watched'), findsOneWidget);
  });

  testWidgets('a star scores at once, and Clear takes the score away', (
    tester,
  ) async {
    await open(tester, of: row(score: 8));
    await tester.tap(key('Rate 9'));
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(edits.calls, ['rate a 9', 'rate a null']);
  });

  testWidgets('the X closes it, and the bin removes the title with its undo', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('Close'));
    await settle(tester);
    expect(find.byType(QuickPanel), findsNothing);
    expect(edits.calls, isEmpty);

    await tester.longPress(find.byType(LibraryListRow).first);
    await settle(tester);
    await tester.tap(key('Remove from list'));
    await settle(tester);
    expect(edits.calls, ['remove later a']);
    expect(find.byType(QuickPanel), findsNothing);
  });

  for (final (way, size) in [('upright', upright), ('on its side', onSide)]) {
    testWidgets('$way it stands at the foot with every key in sight', (
      tester,
    ) async {
      await open(tester, size: size);
      expect(tester.getRect(find.byType(QuickPanel)).bottom, size.height);
      final keys = find.descendant(
        of: find.byType(QuickPanel),
        matching: find.byType(Pressable),
      );
      // the X, three of the episode, six statuses, ten stars, two at the foot
      expect(keys, findsNWidgets(22));
      for (final element in keys.evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(rect.bottom, lessThanOrEqualTo(size.height - bars.bottom));
        expect(rect.top, greaterThanOrEqualTo(bars.top));
      }
    });
  }

  for (final (way, size) in [('upright', upright), ('on its side', onSide)]) {
    testWidgets('$way Back closes it, and so does a pull down', (tester) async {
      await open(tester, size: size);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(QuickPanel), findsNothing);
      expect(find.byType(LibraryListRow), findsOneWidget);

      await tester.longPress(find.byType(LibraryListRow).first);
      await settle(tester);
      final top = tester.getRect(find.byType(QuickPanel)).topCenter;
      await tester.dragFrom(
        top + const Offset(0, 8),
        Offset(0, size.height / 2),
      );
      await settle(tester);
      expect(find.byType(QuickPanel), findsNothing);
      expect(edits.calls, isEmpty);
    });
  }

  testWidgets('every key but a star on its side is as big as a finger', (
    tester,
  ) async {
    await open(tester);
    for (final element
        in find
            .descendant(
              of: find.byType(QuickPanel),
              matching: find.byType(Pressable),
            )
            .evaluate()) {
      final size = element.size!;
      // the episode's plate lets a finger in over and under it (TapRoom)
      final plate =
          element.findAncestorWidgetOfExactType<EpisodeControl>() != null;
      expect(
        size.height,
        greaterThanOrEqualTo(plate ? TouchTarget.keyHeight : 48),
      );
      expect(size.width, greaterThanOrEqualTo(Tokens.touchTarget));
    }
  });

  testWidgets('why an edit did not go through stands where you are, and '
      'nothing moves', (tester) async {
    final app = await open(tester);
    final before = tester.getSize(find.byType(QuickPanel));
    app.container
        .read(panelNoticeProvider.notifier)
        .say('Still airing', failed: false);
    await tester.pump();
    final notice = tester.getRect(find.text('Still airing'));
    final cover = tester.getRect(find.byType(PhonePanelTop));
    expect(notice.bottom, lessThanOrEqualTo(cover.bottom));
    final line = find.ancestor(
      of: find.text('19 to go'),
      matching: find.byType(Visibility),
    );
    expect(tester.widget<Visibility>(line.first).visible, isFalse);
    expect(tester.getSize(find.byType(QuickPanel)), before);
    app.container.read(panelNoticeProvider.notifier).clear();
    await tester.pump();
  });

  testWidgets('a title off the list takes a status and nothing else', (
    tester,
  ) async {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
    final taken = <String>[];
    await loadAppFonts();
    setWindow(tester, upright);
    final shown = row(watched: 0);
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(size: upright),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: overlayAtTopLeft(
              SizedBox(
                width: upright.width,
                child: QuickPanel(
                  row: shown,
                  listed: false,
                  sheet: true,
                  details: CardDetails.forRow(shown, details: null),
                  onStatus: (status) => taken.add(status.name),
                  onMinus: (_) => taken.add('minus'),
                  onPlus: (_) => taken.add('plus'),
                  onSetEpisodes: (_) => taken.add('set'),
                  onOpen: () => taken.add('open'),
                  onRemove: () => taken.add('remove'),
                  onClose: () => taken.add('close'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    for (final label in [
      'Rewatching',
      'One episode more',
      'One episode less',
      'Rate 9',
      'Remove from list',
    ]) {
      await tester.tap(key(label));
    }
    expect(taken, isEmpty);
    await tester.tap(key('Planned'));
    await tester.tap(key('Open details'));
    expect(taken, ['planned', 'open', 'close']);
  });

  // a wholly white cover, the worst there is under light words
  for (final (way, size) in [('upright', upright), ('on its side', onSide)]) {
    testWidgets('$way the words read over a white cover', (tester) async {
      final folder = Directory.systemTemp.createTempSync('konsou_panel');
      addTearDown(() => folder.deleteSync(recursive: true));
      final cover = File('${folder.path}/white.png');
      PictureLook? look;
      await tester.runAsync(() async {
        cover.writeAsBytesSync(await _whitePng());
        look = await PictureLook.read(cover);
      });
      final app = await open(
        tester,
        of: row(
          name:
              'Is It Wrong to Try to Pick Up Girls in a Dungeon? Familia Myth, '
              'Second Season Part Two',
        ),
        size: size,
        cover: cover,
        look: look,
      );
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      final shot = (await tester.runAsync(() async {
        final boundary =
            app.shot.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData();
        return bytes!;
      }))!;
      Color at(double x, double y) {
        final i = (y.round() * size.width.round() + x.round()) * 4;
        return Color.fromARGB(
          255,
          shot.getUint8(i),
          shot.getUint8(i + 1),
          shot.getUint8(i + 2),
        );
      }

      final top = tester.getRect(find.byType(PhonePanelTop));
      // the picture is there: white shows at the top, left of the X
      final x = tester.getRect(key('Close'));
      expect(at(x.left - 4, top.top + 4).computeLuminance(), greaterThan(0.4));

      final lines = find.descendant(
        of: find.byType(PhonePanelTop),
        matching: find.byType(RichText),
      );
      expect(lines, findsWidgets);
      for (final element in lines.evaluate()) {
        final text = element.renderObject! as RenderParagraph;
        final plain = text.text.toPlainText();
        final ink = (text.text.style?.color ?? Tokens.inkSoft)
            .computeLuminance();
        for (final box in text.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: plain.length),
        )) {
          // right over the capitals, where there are no letters
          final corner = text.localToGlobal(
            Offset(box.left, box.top + (box.bottom - box.top) * 0.1),
          );
          for (var dx = 0.0; dx <= box.right - box.left; dx += 4) {
            final under = at(corner.dx + dx, corner.dy).computeLuminance();
            final (light, dark) = (max(ink, under), min(ink, under));
            expect(
              (light + 0.05) / (dark + 0.05),
              greaterThanOrEqualTo(4.5),
              reason: '"$plain" at ${corner + Offset(dx, 0)}',
            );
          }
        }
      }
    });
  }
}

Future<List<int>> _whitePng() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
  final image = await recorder.endRecording().toImage(225, 318);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
