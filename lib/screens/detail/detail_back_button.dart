import 'package:flutter/widgets.dart';

import '../../components/hover_tip.dart';
import '../../components/icon_square_button.dart';
import '../../components/popover_placement.dart';
import '../../icons/app_icons.dart';
import 'jump_bar.dart';

/// The back button, a flat arrow, washed under the pointer, with its name
/// and shortcut in a tip under it as the Library's keys have. It floats over
/// the top of the Detail page and moves into the [JumpBar] at the top, the
/// same either place.
class DetailBackButton extends StatelessWidget {
  const DetailBackButton({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => HoverTip(
    label: 'Back',
    keys: 'Alt+Left',
    place: placePopover,
    child: IconSquareButton(
      icon: AppIcons.arrowLeft,
      label: 'Back',
      flat: true,
      onPressed: onBack,
    ),
  );
}
