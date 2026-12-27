import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// [duration], or zero when the system asks for less motion.
Duration chooseMotionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

/// The springs and times that are not the same under a finger as on the PC.
/// What moves asks here, not [Tokens].
abstract final class Motion {
  /// A sheet, the side menu or a page that comes up as a panel, both ways.
  static double get panelResponse =>
      TouchTarget.active ? Tokens.touchOpenResponse : Tokens.springResponse;

  static double get popoverOpenResponse => TouchTarget.active
      ? Tokens.touchOpenResponse
      : Tokens.popoverOpenResponse;

  static double get popoverCloseResponse => TouchTarget.active
      ? Tokens.touchCloseResponse
      : Tokens.popoverCloseResponse;

  static Duration get pageFadeIn =>
      TouchTarget.active ? Tokens.touchPageFadeIn : Tokens.pageFadeIn;

  static Duration get pageFadeOut =>
      TouchTarget.active ? Tokens.touchPageFadeOut : Tokens.pageFadeOut;
}
