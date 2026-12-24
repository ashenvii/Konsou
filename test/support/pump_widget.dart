import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/one_line_text.dart';

/// Sizes the test window to [physicalSize] at [pixelRatio] pixels a point,
/// put back after the test.
void setWindow(
  WidgetTester tester,
  Size physicalSize, {
  double pixelRatio = 1,
}) {
  tester.view
    ..physicalSize = physicalSize
    ..devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);
}

/// The line [text] stands on, to measure where it is: the text inside is laid
/// out taller than the line.
Finder lineOf(Finder text) =>
    find.ancestor(of: text, matching: find.byType(OneLineText));

/// Answers the window manager as a window of [size] would, since a test has
/// no window and the shell asks for its bounds on first run.
void mockWindowBounds(Size size) => TestDefaultBinaryMessengerBinding
    .instance
    .defaultBinaryMessenger
    .setMockMethodCallHandler(
      const MethodChannel('window_manager'),
      (call) async => call.method == 'getBounds'
          ? {'x': 0.0, 'y': 0.0, 'width': size.width, 'height': size.height}
          : null,
    );

/// Puts a widget in the smallest tree the components need.
Future<void> pumpWidget(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

/// Puts [children] side by side, as narrow as they are, in the smallest tree.
Future<void> pumpRow(WidgetTester tester, List<Widget> children) =>
    pumpWidget(tester, Row(mainAxisSize: MainAxisSize.min, children: children));

/// An overlay with [child] at its top left, so a popover it opens has
/// somewhere to go.
// the surface an app has, which tells a popover of a press outside it, over a
// ground, which the app's pages have everywhere
Widget overlayAtTopLeft(Widget child) => TapRegionSurface(
  child: Overlay(
    initialEntries: [
      OverlayEntry(
        builder: (_) => ColoredBox(
          color: const Color(0x00000000),
          child: Align(alignment: Alignment.topLeft, child: child),
        ),
      ),
    ],
  ),
);

/// Puts [child] at the top left of an overlay in an 800 by 600 window, for
/// widgets that open popovers.
Future<void> pumpInOverlay(WidgetTester tester, Widget child) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: overlayAtTopLeft(child),
        ),
      ),
    );

/// Sizes the window to [size] and puts [child] in it, reading [container].
Future<void> pumpInWindow(
  WidgetTester tester,
  ProviderContainer container,
  Size size,
  Widget child,
) async {
  setWindow(tester, size);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: child,
        ),
      ),
    ),
  );
}

/// The fill color of the first ColoredBox or Container color under [of].
Color? fillOf(WidgetTester tester, Finder of) {
  final box = find.descendant(of: of, matching: find.byType(ColoredBox));
  if (box.evaluate().isNotEmpty) {
    return tester.widget<ColoredBox>(box.first).color;
  }
  final container = find.descendant(of: of, matching: find.byType(Container));
  if (container.evaluate().isNotEmpty) {
    return tester.widget<Container>(container.first).color;
  }
  return null;
}

/// Focuses the control [inside] is drawn in, as Tab would.
void focusAround(WidgetTester tester, Finder inside) {
  final near = Focus.of(tester.element(inside));
  final node = [
    near,
    ...near.ancestors,
  ].firstWhere((node) => node.canRequestFocus);
  node.requestFocus();
}

/// A mouse pointer placed at [location], taken away after the test.
Future<TestGesture> hoverMouse(
  WidgetTester tester, {
  Offset location = Offset.zero,
}) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: location);
  addTearDown(mouse.removePointer);
  return mouse;
}
