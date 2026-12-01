import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/faded.dart';
import 'package:konsou/design/tokens.dart';

import '../support/pump_widget.dart';

void main() {
  bool filtered(WidgetTester tester) {
    final layers = <Layer>[];
    void walk(Layer? layer) {
      while (layer != null) {
        layers.add(layer);
        if (layer is ContainerLayer) walk(layer.firstChild);
        layer = layer.nextSibling;
      }
    }

    walk(tester.binding.renderViews.first.debugLayer);
    return layers.any((layer) => layer is ColorFilterLayer);
  }

  const cover = SizedBox(
    width: 40,
    height: 60,
    child: ColoredBox(color: Tokens.pop),
  );

  testWidgets('no fade draws with no filter layer; a fade adds one and '
      'keeps the same cover', (tester) async {
    await pumpWidget(tester, const Faded(on: false, child: cover));
    expect(filtered(tester), isFalse);
    final before = tester.element(find.byType(ColoredBox));
    await pumpWidget(tester, const Faded(on: true, child: cover));
    await tester.pump(Tokens.motionQuick);
    expect(filtered(tester), isTrue);
    expect(identical(tester.element(find.byType(ColoredBox)), before), isTrue);
    await pumpWidget(tester, const Faded(on: false, child: cover));
    await tester.pump(Tokens.motionQuick);
    expect(filtered(tester), isFalse);
  });
}
