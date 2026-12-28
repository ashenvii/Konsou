import 'dart:math' show max;

import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_menu.dart';
import 'cap_centered_text.dart';
import 'measure_text.dart';
import 'menu_switcher.dart';
import 'touch_target.dart';

/// A page heading with its count that opens a menu to switch the view.
class HeadingSwitcher extends StatelessWidget {
  const HeadingSwitcher({
    super.key,
    required this.title,
    required this.current,
    required this.count,
    required this.entries,
    this.footnote,
    this.room = double.infinity,
  });

  final String title;
  final String current;
  final String? count;
  final List<MenuEntry> entries;
  final String? footnote;

  /// How wide it may get. The page's name goes first, for every view alike so
  /// it does not come and go between them, then the count; the menu has both.
  final double room;

  @override
  Widget build(BuildContext context) {
    // the page's name is the quiet word, in the soft ink of the keys beside
    // it; the view you are on is the one to read, in ink
    final menu = AppText.label(Tokens.ink);
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(String text) =>
        measureText(text, menu, textScaler: scaler).width.ceilToDouble();
    double withCount(String view, String? count) =>
        MenuSwitcher.extraWidthFor(scaler) +
        widthOf(view) +
        (count == null ? 0 : Tokens.space2 + widthOf(count));
    final widest = [
      for (final entry in entries) withCount(entry.label, entry.count),
    ].fold(0.0, max);
    final named = widthOf(title) + Tokens.space2 + widest <= room;
    final counted = withCount(current, count) <= room;
    final row = SizedBox(
      height: TouchTarget.keyHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // capitals centred like the menu word, so both share one line
          if (named) ...[
            CapCenteredText(title, style: AppText.label(Tokens.inkSoft)),
            const SizedBox(width: Tokens.space2),
          ],
          MenuSwitcher(
            current: current,
            count: counted ? count : null,
            entries: entries,
            footnote: footnote,
            style: menu,
          ),
        ],
      ),
    );
    // alone, the view's own word stands on the page's edge, not its key
    return named
        ? row
        : Transform.translate(
            offset: const Offset(-Tokens.space2, 0),
            child: row,
          );
  }
}
