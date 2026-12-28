import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'close_only_guard.dart';
import 'flat_key.dart';
import 'icon_face.dart';
import 'key_icon.dart';
import 'measure_text.dart';
import 'pressable.dart';
import 'tap_room.dart';
import 'touch_target.dart';
import 'word_icon.dart';

/// Minus, a [child] that says what it steps, and plus as one plate. Each end
/// lights on its own, steps again and again while held, quicker the longer,
/// and is told how many each step takes. An end with no callback is off.
class StepPlate extends StatelessWidget {
  const StepPlate({
    super.key,
    required this.minusLabel,
    required this.plusLabel,
    required this.onMinus,
    required this.onPlus,
    required this.child,
    this.wide = false,
    this.plusWords,
  });

  final String minusLabel;
  final String plusLabel;
  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;
  final Widget child;

  /// As wide as its room, all of what is over going to [child].
  final bool wide;

  /// Beside the plus, for what one more is: "Episode 8".
  final String? plusWords;

  static Color get _edge => Tokens.ink.withValues(alpha: Tokens.faceEdgeAlpha);

  Widget _step(
    IconDef icon,
    String label,
    ValueChanged<int>? onStep, {
    String? words,
  }) {
    final ink = onStep == null ? Tokens.inkMuted : Tokens.ink;
    return Pressable(
      label: label,
      onPressed: onStep == null ? null : () => onStep(1),
      onRepeat: onStep,
      builder: (context, state) => FlatKey(
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        shrink: false,
        corners: BorderRadius.zero,
        child: words == null
            // as wide as a finger hits, so the wash fills its end of the plate
            ? SizedBox(
                width: TouchTarget.keyHeight + 2 * TouchTarget.overhang,
                child: Center(child: IconFace(icon, color: ink)),
              )
            : _worded(icon, words, ink),
      ),
    );
  }

  static Widget _worded(IconDef icon, String words, Color ink) => Container(
    height: TouchTarget.keyHeight,
    padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KeyIcon(icon, color: ink),
        // the key is named already
        ExcludeSemantics(
          child: CapCenteredText(words, style: AppText.label(ink)),
        ),
      ],
    ),
  );

  /// How wide the plus is with [words] beside it.
  static double plusWidthFor(String words, TextScaler textScaler) =>
      2 * Tokens.space3 +
      WordIcon.sizeFor(textScaler) +
      Tokens.space2 +
      measureText(
        words,
        AppText.label(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble();

  @override
  Widget build(BuildContext context) {
    final line = SizedBox(
      width: 1,
      height: TouchTarget.keyHeight,
      child: ColoredBox(color: _edge),
    );
    final plate = CloseOnlyGuard(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Tokens.ink.withValues(alpha: Tokens.faceAlpha),
          borderRadius: Tokens.keyCorners,
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: Tokens.keyCorners,
            border: Border.all(color: _edge),
          ),
          child: ClipRRect(
            borderRadius: Tokens.keyCorners,
            child: Row(
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              children: [
                TapRoom(child: _step(AppIcons.minus, minusLabel, onMinus)),
                line,
                if (wide)
                  Expanded(child: TapRoom(child: child))
                else
                  TapRoom(child: child),
                line,
                TapRoom(
                  child: _step(
                    AppIcons.plus,
                    plusLabel,
                    onPlus,
                    words: plusWords,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // drawn as tall as the keys beside it, and hit over a finger's height
    return SizedBox(
      height: TouchTarget.keyHeight + 2 * TouchTarget.overhang,
      child: Center(
        widthFactor: wide ? null : 1,
        child: SizedBox(
          height: TouchTarget.keyHeight,
          child: TapRoom.around(child: plate),
        ),
      ),
    );
  }
}
