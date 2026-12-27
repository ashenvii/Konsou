import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_button.dart';
import 'floating_panel.dart';
import 'row_glide.dart';
import 'sheet_hold.dart';
import 'sheet_layer.dart';

/// A question over the dimmed page before something large: what happens in
/// [text], [cancel], and [action] in the action's own words.
class ConfirmSheet extends StatelessWidget {
  const ConfirmSheet({
    super.key,
    required this.title,
    required this.text,
    required this.action,
    required this.onConfirm,
    required this.onCancel,
    this.choice,
    this.cancel = 'Cancel',
    this.kind = ButtonKind.primary,
  });

  final String title;
  final String text;
  final String action;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// What the key that does not do it says.
  final String cancel;

  /// Something to decide along with it, such as a [CheckRow].
  final Widget? choice;

  /// The action's look: red for one that deletes.
  final ButtonKind kind;

  @override
  Widget build(BuildContext context) => SheetLayer(
    onClose: onCancel,
    builder: (context, constraints) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Tokens.space4),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.textScalerOf(context).scale(Tokens.sheetWidth),
          ),
          child: SheetHold(child: FloatingPanel(child: _words())),
        ),
      ),
    ),
  );

  Widget _words() => Padding(
    padding: const EdgeInsets.all(Tokens.space5),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          namesRoute: true,
          child: Text(title, style: AppText.heading.wrapped),
        ),
        const SizedBox(height: Tokens.space3),
        Text(text, style: AppText.paragraph(Tokens.inkSoft)),
        if (choice case final choice?) ...[
          const SizedBox(height: Tokens.space4),
          RowGlideScope(inset: RowGlideScope.pageInset, child: choice),
        ],
        const SizedBox(height: Tokens.space5),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: Tokens.space3,
          runSpacing: Tokens.space3,
          children: [
            AppButton(
              label: cancel,
              kind: ButtonKind.secondary,
              onPressed: onCancel,
            ),
            AppButton(label: action, kind: kind, onPressed: onConfirm),
          ],
        ),
      ],
    ),
  );
}
