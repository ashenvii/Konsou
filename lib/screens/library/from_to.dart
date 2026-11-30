import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// A range filter's two halves side by side, each under its name: From and
/// To, as typed fields or as steppers.
class FromTo extends StatelessWidget {
  const FromTo({super.key, required this.from, required this.to});

  final Widget from;
  final Widget to;

  @override
  Widget build(BuildContext context) {
    Widget half(String name, Widget control) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OneLineText(
          name,
          style: AppText.label(Tokens.inkMuted, size: Tokens.text1),
        ),
        const SizedBox(height: Tokens.space1),
        control,
      ],
    );
    return Row(
      children: [
        Expanded(child: half('From', from)),
        const SizedBox(width: Tokens.space3),
        Expanded(child: half('To', to)),
      ],
    );
  }
}
