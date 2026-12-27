import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/screens/settings/shortcut_list.dart';

import '../../support/pump_widget.dart';
import '../../support/render_png.dart' show loadAppFonts;

void main() {
  for (final textScale in [1.0, 1.5, 2.0]) {
    testWidgets('the keys stay in a narrow list, text at $textScale', (
      tester,
    ) async {
      await loadAppFonts();
      await pumpWidget(
        tester,
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: SizedBox(
            width: 300,
            child: Column(
              children: [
                for (final place in ShortcutPlace.values)
                  ShortcutList(
                    place: place,
                    shortcuts: [
                      for (final each in appShortcuts)
                        if (each.place == place) each,
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
      final problems = <String>[];
      for (Object? error; (error = tester.takeException()) != null;) {
        problems.add('$error');
      }
      expect([
        for (final each in problems)
          if (!each.contains('on the bottom')) each,
      ], isEmpty);
    });
  }
}
