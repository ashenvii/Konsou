import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'row_glide.dart';
import 'floating_panel.dart';
import 'hairline.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'hover_tip.dart';
import 'key_cap.dart';
import 'motion.dart';
import 'panel_frame.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// One row of an [AppMenu]: label, action, shortcut and look.
class MenuEntry {
  const MenuEntry({
    required this.label,
    required this.onPressed,
    this.shortcut,
    this.selected = false,
    this.destructive = false,
    this.count,
    this.value,
    this.hairlineAbove = false,
    this.showKeys = false,
    this.opensMenu = false,
    this.menuOpen = false,
  });

  final String label;

  /// Shows [shortcut] as key caps at the row's end, not only in its tip.
  final bool showKeys;

  /// Opens a menu of its own beside it: a chevron at the row's end.
  final bool opensMenu;

  /// Whether the menu it opens is showing, for a screen reader.
  final bool menuOpen;
  final VoidCallback? onPressed;

  final String? shortcut;

  final bool selected;

  final bool destructive;

  /// A number at the row's end, in tally type.
  final String? count;

  /// A word at the row's end, in the row's own type: the value a row that
  /// opens a menu sets.
  final String? value;

  final bool hairlineAbove;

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
      value: value,
      hairlineAbove: hairlineAbove,
      showKeys: showKeys,
      opensMenu: opensMenu,
      menuOpen: menuOpen,
    );
  }
}

/// The floating menu of [MenuEntry] rows.
class AppMenu extends StatelessWidget {
  const AppMenu({
    super.key,
    required this.entries,
    this.footnote,
    this.panel = true,
    this.marks,
    this.tickAtEnd = false,
  });

  /// Room for the check marks: by default only once a row is checked; on
  /// for a list of choices that starts with none, so the labels never move.
  final bool? marks;

  /// The check mark goes at the row's end, so nothing moves as it comes, for
  /// rows beside others with no marks.
  final bool tickAtEnd;

  final List<MenuEntry> entries;

  /// Off for rows inside a panel of their own, as a filter's values are.
  final bool panel;

  final String? footnote;

  static const minWidth = 200.0;

  @override
  Widget build(BuildContext context) {
    final marks =
        !tickAtEnd && (this.marks ?? entries.any((entry) => entry.selected));
    final rows = RowGlideScope(
      corners: Tokens.coverCorners,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in entries) ...[
            if (entry.hairlineAbove) const _GroupLine(),
            _MenuRow(entry, showMarks: marks, tickAtEnd: tickAtEnd),
          ],
          if (footnote != null) ...[
            const _GroupLine(),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space3,
                vertical: Tokens.space1,
              ),
              // soft ink: muted ink on the surface fill is under 4.5:1
              child: Text(footnote!, style: AppText.caption(Tokens.inkSoft)),
            ),
          ],
        ],
      ),
    );
    if (!panel) return rows;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: minWidth),
      // it floats over the page; its rows sit a step in from the edge, so
      // a row's wash has room around it
      child: IntrinsicWidth(
        child: FloatingPanel(
          // it scrolls where the window is too low for it
          child: PanelScroll(
            still: true,
            padding: const EdgeInsets.all(Tokens.space1),
            children: [rows],
          ),
        ),
      ),
    );
  }
}

/// The line between two groups of a menu's rows. It starts and ends with
/// their text, clear of the rows' highlight above and below.
class _GroupLine extends StatelessWidget {
  const _GroupLine();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(
      horizontal: Tokens.space3,
      vertical: Tokens.space1,
    ),
    child: Hairline.inPanel(),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(
    this.entry, {
    required this.showMarks,
    required this.tickAtEnd,
  });

  final MenuEntry entry;
  final bool showMarks;
  final bool tickAtEnd;

  @override
  Widget build(BuildContext context) {
    final keys = entry.shortcut;
    // a row's key is named in a tip beside it after a short hover, unless
    // the row shows it already
    if (keys == null || entry.showKeys) return _row(context);
    return HoverTip(label: entry.label, keys: keys, child: _row(context));
  }

  Widget _row(BuildContext context) {
    return Pressable(
      onPressed: entry.onPressed,
      // the check says it on screen
      selected: showMarks || tickAtEnd ? entry.selected : null,
      expanded: entry.opensMenu ? entry.menuOpen : null,
      builder: (context, state) {
        final ink = entry.destructive ? Tokens.red : Tokens.ink;
        // washed like the flat keys, without their shrink
        return RowGlide(
          on: state.hovered || state.focused,
          child: FlatKey(
            sunk: state.pressed,
            shrink: false,
            corners: Tokens.coverCorners,
            child: Container(
              height: TouchTarget.keyHeight,
              padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
              child: Row(
                children: [
                  if (showMarks)
                    SizedBox(
                      width: Tokens.iconSize + Tokens.space4,
                      // the label is centred on its capitals, so the mark is
                      // centred on the row and fades in when it shows
                      child: entry.selected
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: _Tick(
                                entry.destructive ? ink : Tokens.pop,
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
                  if (entry.showKeys)
                    if (entry.shortcut case final keys?) ...[
                      const SizedBox(width: Tokens.space4),
                      KeyCaps(keys),
                    ],
                  if (entry.count ?? entry.value case final end?) ...[
                    const SizedBox(width: Tokens.space4),
                    CapCenteredText(
                      end,
                      style:
                          (entry.count == null ? AppText.label : AppText.tally)(
                            entry.selected ? Tokens.ink : Tokens.inkSoft,
                          ),
                    ),
                  ],
                  if (tickAtEnd && entry.selected) const _Tick(Tokens.pop),
                  // last, so the chevrons of rows that open a menu line up
                  if (entry.opensMenu) ...[
                    SizedBox(
                      width: (entry.count ?? entry.value) == null
                          ? Tokens.space4
                          : Tokens.space2,
                    ),
                    const AppIcon(
                      AppIcons.chevronRight,
                      size: Tokens.iconSize,
                      color: Tokens.inkMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A chosen row's check mark, fading in as it is picked.
class _Tick extends StatelessWidget {
  const _Tick(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: chooseMotionDuration(context, Tokens.motionOpen),
    curve: Curves.easeOut,
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: AppIcon(AppIcons.check, size: Tokens.iconSize, color: color),
  );
}
