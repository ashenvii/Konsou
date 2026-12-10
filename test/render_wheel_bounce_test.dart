import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/smooth_scroll.dart';
import 'package:konsou/design/text_styles.dart';
import 'package:konsou/design/tokens.dart';

import 'support/render_png.dart';

/// Records where a bouncing list is on every frame while the wheel pushes it
/// at its ends, and draws the runs as a chart, for looking at the motion.
/// Does nothing in `check`. Set KONSOU_SHOTS to an output folder and
/// KONSOU_TRACE to a label (such as before or after) and run this file; with
/// both a before and an after saved, it draws them one above the other.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final label = Platform.environment['KONSOU_TRACE'];

  // each run: where the list starts, then the wheel notches as (frame, dy)
  const runs = {
    'glide into the top': (start: 150.0, notches: [(0, -100.0), (3, -100.0)]),
    'three quick notches at the top': (
      start: 0.0,
      notches: [(0, -100.0), (4, -100.0), (8, -100.0)],
    ),
    'one notch at the bottom': (start: -1.0, notches: [(0, 100.0)]),
  };
  const frames = 60;

  testWidgets('record the wheel at the ends', (tester) async {
    final traces = <String, List<double>>{};
    for (final MapEntry(key: name, value: run) in runs.entries) {
      final controller = SmoothScrollController();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Listener(
            onPointerSignal: controller.onWheel,
            child: ListView.builder(
              controller: controller,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemExtent: 50,
              itemCount: 40,
              itemBuilder: (context, index) => Text('$index'),
            ),
          ),
        ),
      );
      final end = controller.position.maxScrollExtent;
      controller.jumpTo(run.start < 0 ? end : run.start);
      await tester.pump();
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(pointer.hover(const Offset(100, 100)));
      final trace = <double>[];
      for (var frame = 0; frame < frames; frame++) {
        for (final (at, dy) in run.notches) {
          if (at == frame) {
            await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
          }
        }
        await tester.pump(const Duration(milliseconds: 16));
        // past the top is below zero, past the bottom above the end
        trace.add(controller.offset - (run.start < 0 ? end : 0));
      }
      traces[name] = trace;
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    }
    if (folder == null || label == null) return;
    File('$folder/wheel_$label.json')
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(traces));
  });

  testWidgets('draw before and after', (tester) async {
    if (folder == null) return;
    final before = File('$folder/wheel_before.json');
    final after = File('$folder/wheel_after.json');
    if (!before.existsSync() || !after.existsSync()) return;
    await loadAppFonts();
    final sets = {
      'Before': jsonDecode(before.readAsStringSync()) as Map<String, dynamic>,
      'After': jsonDecode(after.readAsStringSync()) as Map<String, dynamic>,
    };
    const chart = Size(300, 170);
    await renderPng(
      tester,
      size: Size(chart.width * runs.length + 40, chart.height * 2 + 160),
      path: '$folder/wheel_bounce.png',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Tokens.chassisTop,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final MapEntry(key: title, value: traces)
                    in sets.entries) ...[
                  Text(title, style: AppText.heading),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final name in runs.keys)
                        SizedBox.fromSize(
                          size: chart,
                          child: CustomPaint(
                            painter: _TracePainter(name, [
                              for (final value in traces[name] as List)
                                (value as num).toDouble(),
                            ]),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  });
}

// the list's place per frame: the end is the middle line, past it is up
class _TracePainter extends CustomPainter {
  _TracePainter(this.name, this.trace);

  final String name;
  final List<double> trace;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 16.0;
    final plot = Rect.fromLTRB(pad, 22, size.width - pad, size.height - pad);
    final top = name.contains('top');
    // past the end, in pixels, positive; the list side below the line
    final past = [for (final v in trace) top ? -v : v];
    const range = 80.0;
    double y(double v) =>
        plot.center.dy - (v.clamp(-range, range) / range) * plot.height / 2;
    final ink = Paint()
      ..color = Tokens.inkMuted
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(plot.left, plot.center.dy),
      Offset(plot.right, plot.center.dy),
      ink,
    );
    final words = TextPainter(
      text: TextSpan(
        text:
            '$name  (max ${past.reduce(math.max).toStringAsFixed(0)} px past)',
        style: AppText.caption(Tokens.inkSoft),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);
    words.paint(canvas, const Offset(pad, 2));
    final line = Path();
    final dot = Paint()..color = Tokens.pop;
    for (final (i, v) in past.indexed) {
      final point = Offset(
        plot.left + plot.width * i / (past.length - 1),
        y(v),
      );
      i == 0
          ? line.moveTo(point.dx, point.dy)
          : line.lineTo(point.dx, point.dy);
      canvas.drawCircle(point, 1.6, dot);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = Tokens.pop
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_TracePainter old) => false;
}
