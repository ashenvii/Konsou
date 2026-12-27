import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import 'close_only_guard.dart';
import 'flat_key.dart';
import 'icon_face.dart';
import 'pressable.dart';
import 'tap_room.dart';
import 'touch_target.dart';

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
  });

  final String minusLabel;
  final String plusLabel;
  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;
  final Widget child;

  static Color get _edge => Tokens.ink.withValues(alpha: Tokens.faceEdgeAlpha);

  Widget _step(IconDef icon, String label, ValueChanged<int>? onStep) =>
      Pressable(
        label: label,
        onPressed: onStep == null ? null : () => onStep(1),
        onRepeat: onStep,
        builder: (context, state) => FlatKey(
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          shrink: false,
          corners: BorderRadius.zero,
          // as wide as a finger hits, so the wash fills its end of the plate
          child: SizedBox(
            width: TouchTarget.keyHeight + 2 * TouchTarget.overhang,
            child: Center(
              child: IconFace(
                icon,
                color: onStep == null ? Tokens.inkMuted : Tokens.ink,
              ),
            ),
          ),
        ),
      );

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
              mainAxisSize: MainAxisSize.min,
              children: [
                TapRoom(child: _step(AppIcons.minus, minusLabel, onMinus)),
                line,
                TapRoom(child: child),
                line,
                TapRoom(child: _step(AppIcons.plus, plusLabel, onPlus)),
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
        widthFactor: 1,
        child: SizedBox(
          height: TouchTarget.keyHeight,
          child: TapRoom.around(child: plate),
        ),
      ),
    );
  }
}
