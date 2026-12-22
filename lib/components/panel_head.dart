import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'hairline.dart';
import 'panel_title.dart';
import 'text_action.dart';

/// The head of a panel of controls: its name, and at the right the one thing
/// that undoes what is set in it. That action is always there, dimmed while
/// there is nothing to undo, so nothing in the panel moves as it is needed.
class PanelHead extends StatelessWidget {
  const PanelHead({
    super.key,
    required this.title,
    required this.action,
    required this.onAction,
    this.leading,
    this.trailing,
  });

  final String title;
  final String action;
  final VoidCallback? onAction;

  /// Stands before the name, as the way back from a page of the panel.
  final Widget? leading;

  /// Stands after the action, as a phone sheet's Done.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.fromLTRB(
          leading == null ? Tokens.space4 : Tokens.space1,
          Tokens.space1,
          Tokens.space1,
          Tokens.space1,
        ),
        child: PanelTitle(
          title,
          leading: leading,
          trailing: [
            TextAction(label: action, quiet: true, onPressed: onAction),
            ?trailing,
          ],
        ),
      ),
      const Hairline(color: Tokens.panelEdge),
    ],
  );
}
