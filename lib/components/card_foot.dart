import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'count_display.dart';

/// The row under a cover in a strip: the count at the right. It shrinks only
/// in a card too narrow for it.
class CardFoot extends StatelessWidget {
  const CardFoot({super.key, required this.count});

  final CardCount count;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Tokens.cardFootHeight,
    child: Align(
      alignment: Alignment.centerRight,
      child: FittedBox(fit: BoxFit.scaleDown, child: CountDisplay.of(count)),
    ),
  );
}
