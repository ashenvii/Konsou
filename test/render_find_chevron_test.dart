import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/components/menu_chevron.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/library/library_find.dart';

import 'support/render_png.dart';
import 'support/pump_widget.dart';

/// Renders the Library's Find opening and shutting, and a chevron turning,
/// as numbered frames, 1 every 16 ms, for looking at the motion. Does nothing
/// in `check`. Set KONSOU_SHOTS to an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  testWidgets('render Find and a chevron frame by frame', (tester) async {
    await loadAppFonts();
    setWindow(tester, const Size(320, 120));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final key = GlobalKey();
    var open = false;
    late StateSetter setOpen;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: shotFrame(
          key,
          ColoredBox(
            color: Tokens.chassisTop,
            child: Padding(
              padding: const EdgeInsets.all(Tokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const LibraryFind(),
                  const SizedBox(height: Tokens.space4),
                  StatefulBuilder(
                    builder: (context, setState) {
                      setOpen = setState;
                      return Transform.scale(
                        scale: 2,
                        child: MenuChevron(color: Tokens.ink, open: open),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final shoot = frameShooter(tester, key, folder!);

    final find = container.read(libraryFindChoiceProvider.notifier);
    await shoot();
    find.open();
    setOpen(() => open = true);
    await shootFrames(tester, shoot, 30);
    find.close();
    setOpen(() => open = false);
    await shootFrames(tester, shoot, 30);
  }, skip: folder == null);
}
