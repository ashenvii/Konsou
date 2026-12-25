import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'panel_title.dart';
import 'panel_head.dart';
import 'tap_room.dart';

/// One group in a panel of controls: its heading, optionally something at the
/// heading's right (how many cards go across, a filter's Clear), and what the
/// group holds.
class PanelGroup extends StatelessWidget {
  const PanelGroup({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;

  /// Stands where a [PanelHead]'s action does, further right than [child].
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Tokens.space4,
      Tokens.space1,
      Tokens.space1,
      0,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelTitle(title, trailing: [?trailing]),
        TapRoom.around(
          child: Padding(
            padding: const EdgeInsets.only(
              right: Tokens.space3,
              bottom: Tokens.space3,
            ),
            child: child,
          ),
        ),
      ],
    ),
  );
}
