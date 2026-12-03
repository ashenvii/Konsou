import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'floating_panel.dart';
import 'hairline.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'hold_row.dart';
import 'hover_tip.dart';
import 'motion.dart';
import 'pressable.dart';

/// One row of an [AppMenu]: label, action, shortcut and look.
class MenuEntry {
  const MenuEntry({
    required this.label,
    required this.onPressed,
    this.shortcut,
    this.selected = false,
    this.destructive = false,
    this.count,
    this.dividerAbove = false,
    this.hold = false,
    this.holdHint,
  });

  final String label;
  final VoidCallback? onPressed;

  final String? shortcut;

  final bool selected;

  final bool destructive;

  final String? count;

  final bool dividerAbove;

  final bool hold;

  final String? holdHint;

  /// The same entry, running [after] once it is picked. A disabled entry stays
  /// disabled.
  MenuEntry thenRun(VoidCallback after) {
    final onPressed = this.onPressed;
    return MenuEntry(
      label: label,
      onPressed: onPressed == null
          ? null
          : () {
              onPressed();
              after();
            },
      shortcut: shortcut,
      selected: selected,
      destructive: destructive,
      count: count,
      dividerAbove: dividerAbove,
      hold: hold,
      holdHint: holdHint,
    );
  }
}

/// The floating menu of [MenuEntry] rows, with hold to confirm rows.
class AppMenu extends StatelessWidget {
  const AppMenu({
    super.key,
    required this.entries,
    this.footnote,
    this.panel = true,
    this.marks,
  });

  /// Room for the check marks: by default only once a row is checked; on
  /// for a list of choices that starts with none, so the labels never move.
  final bool? marks;

  final List<MenuEntry> entries;

  /// Off for rows inside a panel of their own, as a filter's values are.
  final bool panel;

  final String? footnote;

  static const minWidth = 200.0;

  @override
  Widget build(BuildContext context) {
    final marks = this.marks ?? entries.any((entry) => entry.selected);
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries) ...[
          if (entry.dividerAbove) const Hairline(),
          entry.hold
              ? HoldRow(
                  label: entry.label,
                  holdTime: Tokens.holdTime,
                  onDone: entry.onPressed,
                  hint: entry.holdHint,
                )
              : _MenuRow(entry, showMarks: marks),
        ],
        if (footnote != null) ...[
          const Hairline(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Tokens.space3,
              vertical: Tokens.space2,
            ),
            // soft ink: muted ink on the surface fill is under 4.5:1
            child: Text(footnote!, style: AppText.caption(Tokens.inkSoft)),
          ),
        ],
      ],
    );
    if (!panel) return rows;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: minWidth),
      // it floats over the page; its rows sit a step in from the edge, so
      // a row's wash has room around it
      child: IntrinsicWidth(
        child: FloatingPanel(
          child: Padding(
            padding: const EdgeInsets.all(Tokens.space1),
            child: rows,
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.entry, {required this.showMarks});

  final MenuEntry entry;
  final bool showMarks;

  @override
  Widget build(BuildContext context) {
    final keys = entry.shortcut;
    // a row's key is named in a tip beside it after a short hover
    if (keys == null) return _row(context);
    return HoverTip(label: entry.label, keys: keys, child: _row(context));
  }

  Widget _row(BuildContext context) {
    return Pressable(
      onPressed: entry.onPressed,
      builder: (context, state) {
        final ink = entry.destructive ? Tokens.red : Tokens.ink;
        // washed like the flat keys, without their shrink
        return FlatKey(
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          shrink: false,
          corners: Tokens.coverCorners,
          child: Container(
            height: Tokens.controlHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
            child: Row(
              children: [
                if (showMarks)
                  SizedBox(
                    width: Tokens.iconSize + Tokens.space4,
                    // the label is centred on its capitals, so the mark is
                    // centred on the row and fades in when it shows
                    child: entry.selected
                        ? TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: chooseMotionDuration(
                              context,
                              Tokens.motionOpen,
                            ),
                            curve: Curves.easeOut,
                            builder: (context, opacity, child) =>
                                Opacity(opacity: opacity, child: child),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: AppIcon(
                                AppIcons.check,
                                size: Tokens.iconSize,
                                color: entry.destructive ? ink : Tokens.pop,
                              ),
                            ),
                          )
                        : null,
                  ),
                Expanded(
                  child: CapCenteredText(
                    entry.label,
                    style: AppText.label(ink, bold: entry.selected),
                  ),
                ),
                if (entry.count != null) ...[
                  const SizedBox(width: Tokens.space4),
                  CapCenteredText(
                    entry.count!,
                    style: AppText.tally(
                      entry.selected ? Tokens.ink : Tokens.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
