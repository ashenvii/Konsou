import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/floating_panel.dart';
import 'package:konsou/components/hover_tip.dart';
import 'package:konsou/components/key_cap.dart';
import 'package:konsou/components/popover_placement.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';
import '../support/render_png.dart';

void main() {
  const window = Size(960, 600);

  Future<Rect> showTip(
    WidgetTester tester,
    String label, {
    String? keys,
  }) async {
    await loadAppFonts();
    setWindow(tester, window);
    await pumpInOverlay(
      tester,
      HoverTip(
        label: label,
        keys: keys,
        place: placePopover,
        child: const SizedBox(width: 200, height: 40),
      ),
    );
    final mouse = await hoverMouse(tester, location: const Offset(500, 500));
    await mouse.moveTo(const Offset(20, 20));
    await tester.pump(Tokens.tipDelay);
    await tester.pumpAndSettle();
    return tester.getRect(find.byType(FloatingPanel));
  }

  testWidgets('a name longer than the window is wide is whole, on more lines', (
    tester,
  ) async {
    final name = List.filled(30, 'Kizumonogatari').join(' ');
    final tip = await showTip(tester, name, keys: 'Enter');
    expect(tester.takeException(), isNull);
    expect(tip.right, lessThanOrEqualTo(window.width));
    final text = tester.getRect(find.text(name));
    expect(text.width, lessThanOrEqualTo(Tokens.detailTextWidth));
    expect(text.height, greaterThan(Tokens.text2 * 2));
    expect(tip.contains(text.bottomRight), isTrue);
    expect(tip.contains(tester.getBottomRight(find.byType(KeyCaps))), isTrue);
  });

  testWidgets('one that fits stays on its line', (tester) async {
    final tip = await showTip(tester, 'Sousou no Frieren');
    expect(tip.height, Tokens.text2 + 2 * Tokens.space2);
  });
}
