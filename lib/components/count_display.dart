import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'focus_ring.dart';
import 'sunk_decoration.dart';

/// A number pair in one sunk display, "4 / 12", like the Detail page's
/// episode display but with no glow. The slash and a unit ("ep", "seasons")
/// are muted. With no [done] it shows the [total] alone: "12 ep". With
/// [digits] both numbers take that many places, [done] to the right of its
/// own and [total] to the left, so a column of displays keeps its slashes in
/// one place. With [progress] it sits on a dark base that fills in pop from
/// the left by that share. Given more width than its numbers need, it takes
/// it and centres them.
class CountDisplay extends StatelessWidget {
  const CountDisplay({
    super.key,
    required this.total,
    this.done,
    this.unit,
    this.digits,
    this.size = Tokens.text2,
    this.progress,
    this.doneField,
    this.edge,
  });

  /// A card's or row's count (`countCard`).
  factory CountDisplay.of(
    CardCount count, {
    Key? key,
    int? digits,
    double size = Tokens.text2,
    double? progress,
    Widget? doneField,
    Color? edge,
  }) => CountDisplay(
    key: key,
    done: count.done,
    total: count.total,
    unit: count.unit,
    digits: digits,
    size: size,
    progress: progress,
    doneField: doneField,
    edge: edge,
  );

  final String? done;
  final String total;
  final String? unit;
  final int? digits;

  /// The numbers' size; a unit is always [Tokens.text1].
  final double size;

  /// How much is watched, 0 to 1, or null for no fill.
  final double? progress;

  /// A field standing in for [done]: the count being typed.
  final Widget? doneField;

  /// A ring drawn over the display's edge, as under the pointer or while it
  /// is typed in.
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    final done = this.done;
    final unit = this.unit;
    final ink = AppText.tally(Tokens.ink, size: size);
    final muted = AppText.tally(Tokens.inkMuted, size: size);
    final small = AppText.tally(Tokens.inkMuted, size: Tokens.text1);
    final spoken = switch ((done, unit)) {
      (null, null) => total,
      (null, final unit?) => '$total $unit',
      (final done?, null) => '$done of $total episodes',
      (final done?, final unit?) => '$done of $total $unit',
    };
    final progress = this.progress;
    final numbers = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space1,
        vertical: Tokens.displayInset,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            if (doneField != null) ...[
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: doneField!,
              ),
              TextSpan(text: ' / ', style: muted),
            ] else if (done != null) ...[
              TextSpan(text: done.padLeft(digits ?? 0), style: ink),
              TextSpan(text: ' / ', style: muted),
            ],
            TextSpan(text: total.padRight(digits ?? 0), style: ink),
            if (unit != null) TextSpan(text: ' $unit', style: small),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
    final display = DecoratedBox(
      decoration: progress == null ? sunkDisplay : _progressBase,
      child: ClipRRect(
        borderRadius: Tokens.coverCorners,
        // given more width than the numbers need, it takes it and centres
        // them
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (progress != null)
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: ColoredBox(color: Tokens.popWash),
                ),
              ),
            numbers,
          ],
        ),
      ),
    );
    final edge = this.edge;
    final edged = edge == null
        ? display
        : FocusRing(
            on: true,
            color: edge,
            corners: Tokens.coverCorners,
            child: display,
          );
    // a count being typed is a field a screen reader has to reach
    if (doneField != null) return edged;
    return Semantics(label: spoken, excludeSemantics: true, child: edged);
  }
}

/// A filled count's base: darker than a key cap's face, lighter than the
/// well, so an empty count still reads as a display.
const _progressBase = BoxDecoration(
  color: Tokens.keyCapSlab,
  borderRadius: Tokens.coverCorners,
  boxShadow: [wellLip],
);
