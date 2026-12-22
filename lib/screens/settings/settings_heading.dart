import 'package:flutter/widgets.dart';

import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// The page's name, over the list of parts or, on a phone, over the parts.
class SettingsHeading extends StatelessWidget {
  const SettingsHeading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      'Settings',
      style: AppText.label(Tokens.ink, bold: true, size: Tokens.text4),
    ),
  );
}
