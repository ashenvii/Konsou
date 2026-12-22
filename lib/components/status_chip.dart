import 'dart:math' show max;

import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../library/entry_status.dart';
import 'cap_centered.dart';
import 'measure_text.dart';
import 'pressable.dart';
import 'spring_to.dart';
import 'status_mark.dart';

/// Where a title stands, as a square well with the status icon. While [open]
/// (the highlighted row, the pointer on it, or a card that always says it)
/// the chip opens on a spring to the status word beside the icon. A title not
/// on the list has a ringed well with a plus and the word "Add". A click is
/// told to [onPressed], which opens the status menu; without one the chip
/// only shows.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.open = false,
    this.onPressed,
  });

  /// Null for a title that is not on the list.
  final EntryStatus? status;

  /// Whether the word shows beside the icon.
  final bool open;
  final VoidCallback? onPressed;

  static String _word(EntryStatus? status) => status?.label ?? 'Add';

  static TextStyle _style(Color color) => AppText.caption(color);

  /// How wide the chip is when open, for [status] at [textScaler].
  static double openWidth(EntryStatus? status, TextScaler textScaler) =>
      Tokens.statusChipHeight +
      Tokens.space2 +
      measureText(
        _word(status),
        _style(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble() +
      Tokens.space3;

  /// The widest an open chip gets, so a slot can hold any status.
  static double widest(TextScaler textScaler) => [
    null,
    ...EntryStatus.values,
  ].map((status) => openWidth(status, textScaler)).reduce(max);

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final textScaler = MediaQuery.textScalerOf(context);
    final full = openWidth(status, textScaler);
    final chip = Pressable(
      onPressed: onPressed,
      builder: (context, state) {
        final hovered = onPressed != null && state.hovered;
        final shown = open || hovered;
        final lit = shown && status == null;
        final ink = status != null || lit ? Tokens.ink : Tokens.inkMuted;
        final style = _style(ink);
        return SpringTo(
          value: shown ? 1 : 0,
          builder: (context, t, child) {
            final share = t.clamp(0.0, 1.0);
            return Container(
              width:
                  Tokens.statusChipHeight +
                  (full - Tokens.statusChipHeight) * share,
              height: Tokens.statusChipHeight,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: status == null ? null : Tokens.keyCapFace,
                borderRadius: Tokens.checkboxCorners,
              ),
              // the ring is drawn over the well, so it does not push it in
              foregroundDecoration: status == null
                  ? BoxDecoration(
                      borderRadius: Tokens.checkboxCorners,
                      border: Border.all(
                        color: lit ? Tokens.ink : Tokens.checkboxEdge,
                        width: Tokens.checkboxRing,
                      ),
                    )
                  : null,
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                minWidth: full,
                maxWidth: full,
                child: Row(
                  children: [
                    Container(
                      width: Tokens.statusChipHeight,
                      height: Tokens.statusChipHeight,
                      alignment: Alignment.center,
                      decoration: status == null
                          ? null
                          : BoxDecoration(
                              color: status == EntryStatus.completed
                                  ? Tokens.live
                                  : Tokens.greyFill,
                              borderRadius: Tokens.checkboxCorners,
                            ),
                      child: AppIcon(
                        status == null
                            ? AppIcons.plus
                            : StatusMark.iconFor(status),
                        size: Tokens.statusIconSize,
                        color: status == EntryStatus.completed
                            ? Tokens.onLive
                            : ink,
                      ),
                    ),
                    const SizedBox(width: Tokens.space2),
                    // the capitals, not the line box, sit on the middle; the
                    // word fades in its own ink, so no layer is made
                    CapCentered(
                      style: style,
                      child: Text(
                        _word(status),
                        maxLines: 1,
                        softWrap: false,
                        style: style.copyWith(
                          color: ink.withValues(alpha: ink.a * share),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (onPressed != null) return chip;
    // it only shows, so it is not read as a button that is off
    return Semantics(label: _word(status), excludeSemantics: true, child: chip);
  }
}
