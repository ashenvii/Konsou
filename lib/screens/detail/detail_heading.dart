import 'package:flutter/widgets.dart';

import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// The small muted heading over a block inside a part.
class DetailHeading extends StatelessWidget {
  const DetailHeading(this.title, {super.key, this._color});

  final String title;

  /// Full ink where the heading names a group on a rule.
  Color get color => _color ?? Tokens.inkMuted;
  final Color? _color;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: AppText.caption(color, bold: true)),
  );
}
