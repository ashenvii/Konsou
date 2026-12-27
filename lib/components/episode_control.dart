import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import '../library/row_labels.dart';
import 'close_only_guard.dart';
import 'flat_key.dart';
import 'icon_face.dart';
import 'is_typing.dart';
import 'pressable.dart';
import 'tap_room.dart';
import 'typed_count.dart';
import 'touch_target.dart';

/// The episode you are on as one control: minus, the number, plus. Each part
/// lights on its own. The number is pressed to type; minus and plus step again
/// and again while held, quicker the longer, and are told how many each step
/// takes. A part with no callback is off.
class EpisodeControl extends StatelessWidget {
  const EpisodeControl({
    super.key,
    required this.count,
    required this.progress,
    required this.onSet,
    required this.onMinus,
    required this.onPlus,
  });

  final CardCount count;

  /// How much is watched, 0 to 1, as a line under the number; null for none.
  final double? progress;
  final ValueChanged<int>? onSet;
  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;

  static final _edge = Tokens.ink.withValues(alpha: Tokens.faceEdgeAlpha);

  // a number still being typed is set first, so the step counts from it
  static void _setTyped() {
    if (!isTyping()) return;
    FocusManager.instance
      ..primaryFocus?.unfocus()
      ..applyFocusChangesIfNeeded();
  }

  Widget _step(IconDef icon, String label, ValueChanged<int>? onStep) {
    void step(int by) {
      _setTyped();
      onStep!(by);
    }

    return Pressable(
      label: label,
      onPressed: onStep == null ? null : () => step(1),
      onRepeat: onStep == null ? null : step,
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
  }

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
                TapRoom(
                  child: _step(AppIcons.minus, 'One episode less', onMinus),
                ),
                line,
                TapRoom(
                  child: TypedCount(
                    count: count,
                    progress: progress,
                    onSet: onSet,
                  ),
                ),
                line,
                TapRoom(
                  child: _step(AppIcons.plus, 'One episode more', onPlus),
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
        widthFactor: 1,
        child: SizedBox(
          height: TouchTarget.keyHeight,
          child: TapRoom.around(child: plate),
        ),
      ),
    );
  }
}
