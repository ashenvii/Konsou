import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/new_day.dart';
import 'package:konsou/design/timings.dart';

class _Page extends StatefulWidget {
  const _Page(this.onNewDay);

  final VoidCallback onNewDay;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> with NewDay<_Page> {
  @override
  void onNewDay() => widget.onNewDay();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('a page left open hears of a new day once', (tester) async {
    var now = DateTime(2026, 12, 31, 23, 59);
    var told = 0;
    await withClock(Clock(() => now), () async {
      await tester.pumpWidget(_Page(() => told++));
      await tester.pump(Timings.agoRefresh);
      expect(told, 0);
      now = DateTime(2027, 1, 1, 0, 1);
      await tester.pump(Timings.agoRefresh);
      await tester.pump(Timings.agoRefresh);
      expect(told, 1);
    });
  });
}
