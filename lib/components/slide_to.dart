import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// Scrolls a view to [offset], which is inside its ends. One far away is first
/// brought within a screen, so what lies between does not smear past and is
/// not built on the way. Without animations it is there at once.
extension SlideTo on ScrollController {
  Future<void> slideTo(
    BuildContext context,
    double offset, {
    Curve curve = Curves.easeInOut,
  }) async {
    if (MediaQuery.disableAnimationsOf(context)) return jumpTo(offset);
    final view = position.viewportDimension;
    final away = offset - this.offset;
    if (away.abs() > view) jumpTo(offset - view * away.sign);
    await animateTo(offset, duration: Tokens.motionSlide, curve: curve);
  }
}
