import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'icon_square_button.dart';

/// Minus and plus for the episode you are on, side by side: in Detail's
/// controls and the quick panel. Minus is off when [onMinus] is null. [flat]
/// draws them as flat tools, for a menu where raised keys would weigh too
/// much.
class EpisodeSteppers extends StatelessWidget {
  const EpisodeSteppers({
    super.key,
    required this.onMinus,
    required this.onPlus,
    this.flat = false,
  });

  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final bool flat;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconSquareButton(
          icon: AppIcons.minus,
          label: 'One episode less',
          onPressed: onMinus,
          flat: flat,
        ),
        const SizedBox(width: Tokens.space1),
        IconSquareButton(
          icon: AppIcons.plus,
          label: 'One episode more',
          onPressed: onPlus,
          flat: flat,
        ),
      ],
    );
  }
}
