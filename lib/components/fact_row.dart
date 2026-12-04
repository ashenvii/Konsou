import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';

/// A fact as a label beside its value, the value wrapping under itself. A
/// [child] stands in for the value, such as a skeleton while it loads.
class FactRow extends StatelessWidget {
  const FactRow(this.label, {super.key, this.value = '', this.child});

  final String label;
  final String value;
  final Widget? child;

  static const _labelWidth = Tokens.space5 * 4;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Tokens.space1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // the label column grows with the text, so a label never breaks
            // mid-word under large text
            width: MediaQuery.textScalerOf(context).scale(_labelWidth),
            child: Text(label, style: AppText.paragraph(Tokens.inkMuted)),
          ),
          Expanded(
            child:
                child ?? Text(value, style: AppText.paragraph(Tokens.inkSoft)),
          ),
        ],
      ),
    );
  }
}
