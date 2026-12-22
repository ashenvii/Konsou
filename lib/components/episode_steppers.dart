import 'package:flutter/widgets.dart';

import 'close_only_guard.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'icon_square_button.dart';

/// Minus and plus for the episode you are on, side by side: in Detail's
/// controls and the quick panel. Held, each steps again and again, quicker
/// the longer it is held; it is told how many each step takes. Minus is off
/// when [onMinus] is null.
class EpisodeSteppers extends StatelessWidget {
  const EpisodeSteppers({
    super.key,
    required this.onMinus,
    required this.onPlus,
  });

  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;

  @override
  Widget build(BuildContext context) {
    final minus = onMinus;
    final plus = onPlus;
    return CloseOnlyGuard(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconSquareButton(
            icon: AppIcons.minus,
            label: 'One episode less',
            onPressed: minus == null ? null : () => minus(1),
            onRepeat: onMinus,
          ),
          const SizedBox(width: Tokens.space1),
          IconSquareButton(
            icon: AppIcons.plus,
            label: 'One episode more',
            onPressed: plus == null ? null : () => plus(1),
            onRepeat: onPlus,
          ),
        ],
      ),
    );
  }
}
