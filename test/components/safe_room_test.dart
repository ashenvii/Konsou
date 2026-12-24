import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/components/safe_room.dart';

void main() {
  testWidgets('the bars are not told as room', (tester) async {
    tester.view
      ..physicalSize = const Size(915, 412)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Size told;
    late EdgeInsets left;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(915, 412),
            padding: EdgeInsets.fromLTRB(30, 24, 0, 48),
          ),
          child: SafeRoom(
            child: Builder(
              builder: (context) {
                told = MediaQuery.sizeOf(context);
                left = MediaQuery.paddingOf(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    expect(told, const Size(885, 340));
    expect(tester.getSize(find.byType(SizedBox)), told);
    expect(left, EdgeInsets.zero);
  });
}
